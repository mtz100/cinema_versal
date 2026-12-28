import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/movie_model.dart';

class MovieService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('movies');

  List<MovieModel> _mapDocs(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs
        .map((d) => MovieModel.fromMap(d.id, d.data()))
        .toList();
    list.sort((a, b) {
      if (a.createdAt != null && b.createdAt != null) {
        return b.createdAt!.compareTo(a.createdAt!);
      }
      return a.title.compareTo(b.title);
    });
    return list;
  }

  // --- Admin functions ---
  Stream<List<MovieModel>> watchMovies() {
    return _col.snapshots().map(_mapDocs);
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
    return watchAllMovies().map((all) {
      final featured = all.where((m) => m.isFeatured).toList();
      if (featured.isEmpty) return all.take(4).toList();
      return featured;
    });
  }

  Stream<List<MovieModel>> watchPopularMovies() {
    return watchAllMovies().map((all) {
      final popular = all.where((m) => m.isPopular).toList();
      if (popular.isEmpty) return all;
      return popular;
    });
  }

  Stream<List<MovieModel>> watchAllMovies() {
    return _col.snapshots().map(_mapDocs);
  }
}
