import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cinema_versal/core/utils/trailer_launcher.dart';
import 'package:cinema_versal/models/booking_model.dart';
import 'package:cinema_versal/models/hall_model.dart';
import 'package:cinema_versal/models/movie_model.dart';
import 'package:cinema_versal/models/showtime_model.dart';
import 'package:cinema_versal/models/user_model.dart';
import 'package:cinema_versal/services/admin_seed_service.dart';

void main() {
  group('HallModel', () {
    test('defaults rows and seatsPerRow to safe positive values if missing or zero', () {
      final hall = HallModel.fromMap('hall-1', {
        'cinemaId': 'cinema-1',
        'name': 'Cinema Hall',
        'totalSeats': 50,
      });

      expect(hall.id, 'hall-1');
      expect(hall.totalSeats, 50);
      expect(hall.rows, greaterThan(0));
      expect(hall.seatsPerRow, greaterThan(0));
    });
  });
  group('ShowtimeModel', () {
    test('parses Firestore timestamps and numeric prices', () {
      final showtimeDate = DateTime.now().add(const Duration(days: 1));
      final showtime = ShowtimeModel.fromMap('showtime-1', {
        'movieId': 'movie-1',
        'movieTitle': 'Test Movie',
        'cinemaId': 'cinema-1',
        'cinemaName': 'Test Cinema',
        'hallId': 'hall-1',
        'hallName': 'Test Hall',
        'dateTime': Timestamp.fromDate(showtimeDate),
        'price': 150,
        'bookedSeats': ['A1', 'A2'],
      });

      expect(showtime.id, 'showtime-1');
      expect(showtime.dateTime, showtimeDate);
      expect(showtime.price, 150);
      expect(showtime.bookedSeats, ['A1', 'A2']);
      expect(showtime.isPast, isFalse);
    });

    test('recognizes past showtimes', () {
      final showtime = ShowtimeModel(
        movieId: 'movie-1',
        movieTitle: 'Test Movie',
        cinemaId: 'cinema-1',
        cinemaName: 'Test Cinema',
        hallId: 'hall-1',
        hallName: 'Test Hall',
        dateTime: DateTime.now().subtract(const Duration(hours: 1)),
        price: 150,
      );

      expect(showtime.isPast, isTrue);
    });
  });

  group('BookingModel', () {
    test('copyWith attaches the Firestore booking ID to the QR ticket', () {
      final showtimeDate = DateTime.now().add(const Duration(days: 1));
      final booking = BookingModel(
        userId: 'user-1',
        showtimeId: 'showtime-1',
        movieTitle: 'Test Movie',
        cinemaName: 'Test Cinema',
        hallName: 'Test Hall',
        showtimeDateTime: showtimeDate,
        seats: const ['A1', 'A2'],
        totalPrice: 300,
        createdAt: DateTime.now(),
      );

      final savedBooking = booking.copyWith(id: 'booking-1');

      expect(savedBooking.id, 'booking-1');
      expect(savedBooking.userId, booking.userId);
      expect(savedBooking.showtimeId, booking.showtimeId);
      expect(savedBooking.seats, booking.seats);
      expect(savedBooking.totalPrice, booking.totalPrice);
    });
  });

  group('UserModel', () {
    test('new accounts default to regular users', () {
      const user = UserModel(
        uid: 'user-1',
        username: 'Movie Guest',
        email: 'guest@example.com',
        phone: '01000000000',
      );

      expect(user.role, 'user');
      expect(user.isAdmin, isFalse);
    });

    test('only the admin role receives admin access', () {
      const admin = UserModel(
        uid: 'admin-1',
        username: 'Cinema Manager',
        email: 'admin@example.com',
        phone: '01000000001',
        role: 'admin',
      );

      expect(admin.isAdmin, isTrue);
    });
  });

  group('MovieModel', () {
    test('defaults coverUrl, trailerUrl, and releaseStatus for legacy docs', () {
      final movie = MovieModel.fromMap('movie-1', {
        'title': 'Legacy Film',
        'description': 'Desc',
        'genre': 'Action',
        'duration': 120,
        'rating': 8.5,
        'price': 150,
        'posterUrl': 'https://example.com/poster.jpg',
      });

      expect(movie.coverUrl, '');
      expect(movie.trailerUrl, '');
      expect(movie.releaseStatus, MovieModel.statusNowShowing);
      expect(movie.hasCover, isFalse);
      expect(movie.hasTrailer, isFalse);
      expect(movie.displayCoverUrl, 'https://example.com/poster.jpg');
      expect(movie.isNowShowing, isTrue);
      expect(movie.isComingSoon, isFalse);
    });

    test('serializes and parses coverUrl, trailerUrl, and coming_soon status', () {
      const movie = MovieModel(
        id: 'movie-2',
        title: 'Upcoming Film',
        description: 'Desc',
        genre: 'Sci-Fi',
        duration: 140,
        rating: 9.0,
        price: 200,
        posterUrl: 'https://example.com/poster.jpg',
        coverUrl: 'https://example.com/cover.jpg',
        trailerUrl: 'https://youtu.be/dQw4w9WgXcQ',
        releaseStatus: MovieModel.statusComingSoon,
        isFeatured: true,
      );

      final map = movie.toMap();
      expect(map['coverUrl'], 'https://example.com/cover.jpg');
      expect(map['trailerUrl'], 'https://youtu.be/dQw4w9WgXcQ');
      expect(map['releaseStatus'], MovieModel.statusComingSoon);

      final parsed = MovieModel.fromMap('movie-2', map);
      expect(parsed.hasCover, isTrue);
      expect(parsed.hasTrailer, isTrue);
      expect(parsed.displayCoverUrl, 'https://example.com/cover.jpg');
      expect(parsed.isComingSoon, isTrue);
      expect(parsed.isNowShowing, isFalse);
    });
  });

  group('TrailerLauncher', () {
    test('extracts YouTube IDs from standard, short, and shorts URLs', () {
      expect(
        TrailerLauncher.extractYoutubeId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        TrailerLauncher.extractYoutubeId('https://youtu.be/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        TrailerLauncher.extractYoutubeId('https://www.youtube.com/shorts/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        TrailerLauncher.extractYoutubeId('https://example.com/trailer.mp4'),
        isNull,
      );
    });
  });

  group('AdminSeedService', () {
    test('defines 6 Egyptian cinema presets and fixed 50-seat hall capacity', () {
      expect(AdminSeedService.egyptCinemas.length, 6);
      expect(AdminSeedService.fixedHallSeats, 50);
      expect(
        AdminSeedService.fixedHallRows * AdminSeedService.fixedSeatsPerRow,
        50,
      );
    });

    test('builds 3 showtimes on days 28, 29, and 30', () {
      final dates = AdminSeedService.buildShowtimeDates(
        now: DateTime(2026, 12, 25, 23, 0),
        movieIndex: 0,
      );
      expect(dates.length, 3);
      expect(dates.map((d) => d.day).toList(), [28, 29, 30]);
      expect(dates.every((d) => d.year == 2026 && d.month == 12), isTrue);

      final nextMonthDates = AdminSeedService.buildShowtimeDates(
        now: DateTime(2026, 12, 29, 10, 0),
        movieIndex: 1,
      );
      expect(nextMonthDates.map((d) => d.day).toList(), [28, 29, 30]);
      expect(
        nextMonthDates.every((d) => d.year == 2027 && d.month == 1),
        isTrue,
      );
    });
  });
}
