import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cinema_model.dart';
import '../models/hall_model.dart';
import '../models/movie_model.dart';
import '../models/showtime_model.dart';

class EgyptCinemaPreset {
  final String name;
  final String city;
  final String area;

  const EgyptCinemaPreset({
    required this.name,
    required this.city,
    required this.area,
  });
}

class SeedResult {
  final int cinemasAdded;
  final int hallsAdded;
  final int moviesProcessed;
  final int showtimesAdded;
  final int showtimesSkipped;

  const SeedResult({
    required this.cinemasAdded,
    required this.hallsAdded,
    required this.moviesProcessed,
    required this.showtimesAdded,
    required this.showtimesSkipped,
  });
}

class _CinemaWithHall {
  final CinemaModel cinema;
  final HallModel hall;

  const _CinemaWithHall({required this.cinema, required this.hall});
}

class AdminSeedService {
  static const List<EgyptCinemaPreset> egyptCinemas = [
    EgyptCinemaPreset(
      name: 'VOX Mall of Egypt',
      city: 'Giza',
      area: '6th of October',
    ),
    EgyptCinemaPreset(
      name: 'IMAX Americana Plaza',
      city: 'Giza',
      area: 'Sheikh Zayed',
    ),
    EgyptCinemaPreset(
      name: 'Point 90 Cinema',
      city: 'Cairo',
      area: 'New Cairo',
    ),
    EgyptCinemaPreset(
      name: 'Citystars Cinema',
      city: 'Cairo',
      area: 'Nasr City',
    ),
    EgyptCinemaPreset(
      name: 'Cairo Festival City',
      city: 'Cairo',
      area: 'New Cairo',
    ),
    EgyptCinemaPreset(
      name: 'San Stefano Cinema',
      city: 'Alexandria',
      area: 'San Stefano',
    ),
  ];

  static const int fixedHallSeats = 50;
  static const int fixedHallRows = 5;
  static const int fixedSeatsPerRow = 10;

  static const List<int> showtimeHours = [18, 20, 22];
  static const List<int> showtimeMinutes = [0, 30, 0];

  final FirebaseFirestore? firestore;

  AdminSeedService({this.firestore});

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  /// Computes the 3 upcoming showtime dates for days 28, 29, 30.
  static List<DateTime> buildShowtimeDates({
    DateTime? now,
    int movieIndex = 0,
  }) {
    final base = now ?? DateTime.now();
    // If today is on or before day 28 of the current month, use this month's 28/29/30.
    // Otherwise roll to next month's 28/29/30 so showtimes are always upcoming.
    var year = base.year;
    var month = base.month;
    if (base.day > 28) {
      if (month == 12) {
        year += 1;
        month = 1;
      } else {
        month += 1;
      }
    }

    const days = [28, 29, 30];
    return List.generate(3, (slot) {
      final timeSlot = (movieIndex + slot) % showtimeHours.length;
      return DateTime(
        year,
        month,
        days[slot],
        showtimeHours[timeSlot],
        showtimeMinutes[timeSlot],
      );
    });
  }

  /// Ensures 6 Egyptian cinema locations (each with a 50-seat hall) exist
  /// and adds 3 showtimes (days 28, 29, 30) at each movie's exact price.
  Future<SeedResult> seedEgyptCinemasAndShowtimes({DateTime? now}) async {
    final cinemasCol = _db.collection('cinemas');
    final hallsCol = _db.collection('halls');
    final moviesCol = _db.collection('movies');
    final showtimesCol = _db.collection('showtimes');

    var cinemasAdded = 0;
    var hallsAdded = 0;
    var showtimesAdded = 0;
    var showtimesSkipped = 0;

    // 1. Load existing cinemas & halls
    final cinemaSnap = await cinemasCol.get();
    final existingCinemas = cinemaSnap.docs
        .map((d) => CinemaModel.fromMap(d.id, d.data()))
        .toList();

    final hallSnap = await hallsCol.get();
    final hallsByCinema = <String, List<HallModel>>{};
    for (final doc in hallSnap.docs) {
      final hall = HallModel.fromMap(doc.id, doc.data());
      hallsByCinema.putIfAbsent(hall.cinemaId, () => []).add(hall);
    }

    // 2. Ensure the 6 Egyptian cinema locations exist with a 50-seat hall each
    final targetCinemas = <_CinemaWithHall>[];
    for (final preset in egyptCinemas) {
      final existing = existingCinemas.where(
        (c) => c.name.trim().toLowerCase() == preset.name.toLowerCase(),
      );

      CinemaModel cinema;
      if (existing.isNotEmpty) {
        cinema = existing.first;
      } else {
        final model = CinemaModel(
          name: preset.name,
          city: preset.city,
          area: preset.area,
        );
        final docRef = await cinemasCol.add(model.toMap());
        cinema = CinemaModel(
          id: docRef.id,
          name: model.name,
          city: model.city,
          area: model.area,
        );
        existingCinemas.add(cinema);
        cinemasAdded++;
      }

      final cinemaHalls = hallsByCinema[cinema.id] ?? [];
      HallModel hall;
      if (cinemaHalls.isNotEmpty) {
        hall = cinemaHalls.first;
        // Normalize capacity to 50 seats if needed so every hall matches 50 seats
        if (hall.totalSeats != fixedHallSeats) {
          final updated = HallModel(
            id: hall.id,
            cinemaId: cinema.id,
            name: hall.name,
            totalSeats: fixedHallSeats,
            rows: fixedHallRows,
            seatsPerRow: fixedSeatsPerRow,
          );
          await hallsCol.doc(hall.id).update(updated.toMap());
          hall = updated;
        }
      } else {
        const hallName = 'Hall 1';
        final newHall = HallModel(
          cinemaId: cinema.id,
          name: hallName,
          totalSeats: fixedHallSeats,
          rows: fixedHallRows,
          seatsPerRow: fixedSeatsPerRow,
        );
        final hallRef = await hallsCol.add(newHall.toMap());
        hall = HallModel(
          id: hallRef.id,
          cinemaId: cinema.id,
          name: hallName,
          totalSeats: fixedHallSeats,
          rows: fixedHallRows,
          seatsPerRow: fixedSeatsPerRow,
        );
        hallsByCinema[cinema.id] = [hall];
        hallsAdded++;
      }

      targetCinemas.add(_CinemaWithHall(cinema: cinema, hall: hall));
    }

    // 3. Load all movies and existing showtimes
    final moviesSnap = await moviesCol.get();
    final movies = moviesSnap.docs
        .map((d) => MovieModel.fromMap(d.id, d.data()))
        .toList();

    final showtimesSnap = await showtimesCol.get();
    final existingKeys = <String>{};
    for (final doc in showtimesSnap.docs) {
      final st = ShowtimeModel.fromMap(doc.id, doc.data());
      existingKeys.add(_showtimeKey(st.movieId, st.dateTime));
    }

    // 4. Add 3 showtimes (days 28, 29, 30) for every movie using movie.price
    for (var i = 0; i < movies.length; i++) {
      final movie = movies[i];
      final dates = buildShowtimeDates(now: now, movieIndex: i);

      for (var slot = 0; slot < dates.length; slot++) {
        final dt = dates[slot];
        final key = _showtimeKey(movie.id, dt);
        if (existingKeys.contains(key)) {
          showtimesSkipped++;
          continue;
        }

        final venue = targetCinemas[(i * 3 + slot) % targetCinemas.length];
        final showtime = ShowtimeModel(
          movieId: movie.id,
          movieTitle: movie.title,
          cinemaId: venue.cinema.id,
          cinemaName: venue.cinema.name,
          hallId: venue.hall.id,
          hallName: venue.hall.name,
          dateTime: dt,
          price: movie.price,
        );
        await showtimesCol.add(showtime.toMap());
        existingKeys.add(key);
        showtimesAdded++;
      }
    }

    return SeedResult(
      cinemasAdded: cinemasAdded,
      hallsAdded: hallsAdded,
      moviesProcessed: movies.length,
      showtimesAdded: showtimesAdded,
      showtimesSkipped: showtimesSkipped,
    );
  }

  static String _showtimeKey(String movieId, DateTime dt) =>
      '${movieId.trim()}|${dt.year}-${dt.month}-${dt.day}';
}
