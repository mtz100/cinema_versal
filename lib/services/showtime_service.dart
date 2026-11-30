import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/showtime_model.dart';

class ShowtimeService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('showtimes');

  Stream<List<ShowtimeModel>> watchShowtimes() {
    return _col.orderBy('dateTime').snapshots().map(_mapDocs);
  }

  Stream<List<ShowtimeModel>> watchShowtimesForMovie(String movieId) {
    return _col.where('movieId', isEqualTo: movieId).snapshots().map((snap) {
      final showtimes = _mapDocs(snap)
          .where((showtime) => !showtime.isPast)
          .toList();
      showtimes.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return showtimes;
    });
  }

  Future<void> addShowtime(ShowtimeModel showtime) {
    return _col.add(showtime.toMap());
  }

  Future<void> deleteShowtime(String id) {
    return _col.doc(id).delete();
  }

  List<ShowtimeModel> _mapDocs(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    return snap.docs
        .map((doc) => ShowtimeModel.fromMap(doc.id, doc.data()))
        .toList();
  }
}
