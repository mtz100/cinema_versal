import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cinema_model.dart';
import '../models/hall_model.dart';

class CinemaService {
  final CollectionReference<Map<String, dynamic>> _cinemasCol =
      FirebaseFirestore.instance.collection('cinemas');

  final CollectionReference<Map<String, dynamic>> _hallsCol = FirebaseFirestore
      .instance
      .collection('halls');

  // --- Cinemas ---
  Stream<List<CinemaModel>> watchCinemas() {
    return _cinemasCol
        .orderBy('city')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => CinemaModel.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> addCinema(CinemaModel cinema) {
    return _cinemasCol.add(cinema.toMap());
  }

  Future<void> deleteCinema(String id) {
    return _cinemasCol.doc(id).delete();
  }

  // --- Halls ---
  Stream<List<HallModel>> watchHalls(String cinemaId) {
    return _hallsCol
        .where('cinemaId', isEqualTo: cinemaId)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => HallModel.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> addHall(HallModel hall) {
    return _hallsCol.add(hall.toMap());
  }

  Future<void> deleteHall(String id) {
    return _hallsCol.doc(id).delete();
  }

  // --- Get Single Hall (جديد) ---
  Future<HallModel?> getHallById(String hallId) async {
    final doc = await _hallsCol.doc(hallId).get();
    if (!doc.exists || doc.data() == null) return null;
    return HallModel.fromMap(doc.id, doc.data()!);
  }
}
