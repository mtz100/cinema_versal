import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/showtime_model.dart';

class ShowtimeService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('showtimes');

  Stream<List<ShowtimeModel>> watchShowtimes() {
    return _col
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ShowtimeModel.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  // عشان نجيب عروض فيلم معين لليوزر
  Stream<List<ShowtimeModel>> watchShowtimesForMovie(String movieId) {
    // حل مؤقت: بنجيب كل العروض بدون فلترة بالفيلم
    return _col
        .orderBy('dateTime')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ShowtimeModel.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> addShowtime(ShowtimeModel showtime) {
    return _col.add(showtime.toMap());
  }

  Future<void> deleteShowtime(String id) {
    return _col.doc(id).delete();
  }
}
