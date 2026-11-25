import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/movie_model.dart';

class MovieService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('movies');

  // --- Admin functions ---
  Stream<List<MovieModel>> watchMovies() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => MovieModel.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> addMovie(MovieModel movie) {
    return _col.add({
      ...movie.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateMovie(MovieModel movie) {
    return _col.doc(movie.id).update(movie.toMap());
  }

  Future<void> deleteMovie(MovieModel movie) {
    return _col.doc(movie.id).delete();
  }

  // --- User functions ---
  Stream<List<MovieModel>> watchFeaturedMovies() {
    return _col
        .where('isFeatured', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => MovieModel.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<MovieModel>> watchPopularMovies() {
    return _col
        .where('isPopular', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => MovieModel.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<MovieModel>> watchAllMovies() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => MovieModel.fromMap(d.id, d.data())).toList(),
        );
  }
}
