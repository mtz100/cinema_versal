import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/showtime_model.dart';

class ShowtimeService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('showtimes');

  Stream<List<ShowtimeModel>> watchShowtimes() {
    return _col.snapshots().map((snap) {
      final showtimes = _mapDocs(snap);
      showtimes.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return showtimes;
    });
  }

  Stream<List<ShowtimeModel>> watchShowtimesForMovie(
    String movieId, {
    String? movieTitle,
  }) {
    final normalizedMovieId = movieId.trim();
    final normalizedMovieTitle = movieTitle?.trim().toLowerCase();

    return _col.snapshots().map((snap) {
      final now = DateTime.now();
      // Keep showtimes ongoing from today or scheduled in the future (2 hour buffer for running movies)
      final cutoff = now.subtract(const Duration(hours: 2));

      final showtimes = _mapDocs(snap).where((showtime) {
        final matchesId =
            normalizedMovieId.isNotEmpty &&
            showtime.movieId.trim() == normalizedMovieId;
        final matchesTitle =
            normalizedMovieTitle != null &&
            normalizedMovieTitle.isNotEmpty &&
            showtime.movieTitle.trim().toLowerCase() == normalizedMovieTitle;

        final matchesMovie = matchesId || matchesTitle;
        final isAvailable = showtime.dateTime.isAfter(cutoff);

        return matchesMovie && isAvailable;
      }).toList();
      showtimes.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return showtimes;
    });
  }

  /// One-time read used only by the debug panel (no live stream).
  Future<QuerySnapshot<Map<String, dynamic>>> debugGet() =>
      _col.get().timeout(const Duration(seconds: 10));

  Future<void> addShowtime(ShowtimeModel showtime) {
    return _col.add(showtime.toMap());
  }

  Future<void> deleteShowtime(String id) {
    return _col.doc(id).delete();
  }

  List<ShowtimeModel> _mapDocs(QuerySnapshot<Map<String, dynamic>> snap) {
    return snap.docs
        .map((doc) => ShowtimeModel.fromMap(doc.id, doc.data()))
        .toList();
  }
}
