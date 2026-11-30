import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking_model.dart';

class BookingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('bookings');

  Stream<List<String>> watchBookedSeats(String showtimeId) {
    final showtimeStream = _db
        .collection('showtimes')
        .doc(showtimeId)
        .snapshots();
    final bookingsStream = _bookings
        .where('showtimeId', isEqualTo: showtimeId)
        .snapshots();

    return Stream.multi((controller) {
      var fromShowtime = <String>[];
      var fromBookings = <String>[];

      void emit() {
        controller.add({...fromShowtime, ...fromBookings}.toList());
      }

      final showtimeSub = showtimeStream.listen(
        (doc) {
          fromShowtime = _stringList(doc.data()?['bookedSeats']);
          emit();
        },
        onError: controller.addError,
      );
      final bookingSub = bookingsStream.listen(
        (snap) {
          fromBookings = snap.docs
              .expand((doc) => _stringList(doc.data()['seats']))
              .toList();
          emit();
        },
        onError: controller.addError,
      );

      controller.onCancel = () async {
        await showtimeSub.cancel();
        await bookingSub.cancel();
      };
    });
  }

  Stream<List<BookingModel>> watchUserBookings(String userId) {
    return _bookings.where('userId', isEqualTo: userId).snapshots().map((snap) {
      final bookings = snap.docs
          .map((doc) => BookingModel.fromMap(doc.id, doc.data()))
          .toList();
      bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return bookings;
    });
  }

  Stream<List<BookingModel>> watchAllBookings() {
    return _bookings.orderBy('createdAt', descending: true).snapshots().map(
      (snap) => snap.docs
          .map((doc) => BookingModel.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  Future<void> bookSeats({
    required String showtimeId,
    required String userId,
    required List<String> selectedSeats,
    required BookingModel bookingData,
  }) async {
    final showtimeRef = _db.collection('showtimes').doc(showtimeId);
    final legacySnap = await _bookings
        .where('showtimeId', isEqualTo: showtimeId)
        .get();
    final legacySeats = legacySnap.docs
        .expand((doc) => _stringList(doc.data()['seats']))
        .toSet();

    await _db.runTransaction((transaction) async {
      final showSnap = await transaction.get(showtimeRef);
      if (!showSnap.exists) {
        throw Exception('This showtime is no longer available');
      }

      final stored = _stringList(showSnap.data()?['bookedSeats']).toSet();
      final taken = {...stored, ...legacySeats};
      for (final seat in selectedSeats) {
        if (taken.contains(seat)) {
          throw Exception('Seat $seat was just booked. Please choose another.');
        }
      }

      transaction.update(showtimeRef, {
        'bookedSeats': [...taken, ...selectedSeats],
      });
      transaction.set(_bookings.doc(), {
        ...bookingData.toMap(),
        'userId': userId,
      });
    });
  }

  Future<void> cancelBooking(BookingModel booking) async {
    if (booking.id.isEmpty) {
      throw Exception('This booking cannot be cancelled');
    }
    if (!booking.showtimeDateTime.isAfter(DateTime.now())) {
      throw Exception('Past showtimes cannot be cancelled');
    }

    final showtimeRef = _db.collection('showtimes').doc(booking.showtimeId);
    final bookingRef = _bookings.doc(booking.id);

    await _db.runTransaction((transaction) async {
      final bookingSnap = await transaction.get(bookingRef);
      if (!bookingSnap.exists) {
        throw Exception('This booking was already cancelled');
      }
      final showSnap = await transaction.get(showtimeRef);
      if (showSnap.exists) {
        final seats = _stringList(showSnap.data()?['bookedSeats']);
        seats.removeWhere(booking.seats.contains);
        transaction.update(showtimeRef, {'bookedSeats': seats});
      }
      transaction.delete(bookingRef);
    });
  }

  List<String> _stringList(dynamic value) {
    if (value is Iterable) return value.map((item) => item.toString()).toList();
    return [];
  }
}
