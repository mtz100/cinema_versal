import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking_model.dart';

class BookingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // بنجيب كل الحجوزات بتاعة عرض معين عشان نعرف إيه المقاعد المحجوزة
  Stream<List<String>> watchBookedSeats(String showtimeId) {
    return _db
        .collection('bookings')
        .where('showtimeId', isEqualTo: showtimeId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .expand((doc) => List<String>.from(doc['seats'] ?? []))
              .toList(),
        );
  }

  // الحجز باستخدام Transaction عشان نضمن إن مفيش مقعد يتحجز مرتين
  Future<void> bookSeats({
    required String showtimeId,
    required String userId,
    required List<String> selectedSeats,
    required BookingModel bookingData,
  }) async {
    final showtimeRef = _db.collection('showtimes').doc(showtimeId);
    final bookingsRef = _db.collection('bookings');

    await _db.runTransaction((transaction) async {
      // 1. بنجيب كل الحجوزات الحالية للعرض ده
      final bookingsSnapshot = await bookingsRef
          .where('showtimeId', isEqualTo: showtimeId)
          .get();

      final currentlyBooked = bookingsSnapshot.docs
          .expand((doc) => List<String>.from(doc['seats'] ?? []))
          .toSet();

      // 2. نتأكد إن كل مقعد اختاره اليوزر لسه فاضي
      for (var seat in selectedSeats) {
        if (currentlyBooked.contains(seat)) {
          throw Exception(
            'Seat $seat is already booked. Please choose another.',
          );
        }
      }

      // 3. نحفظ الحجز
      final newBookingRef = bookingsRef.doc();
      transaction.set(newBookingRef, bookingData.toMap());
    });
  }
}
