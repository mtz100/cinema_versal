import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking_model.dart';

class BookingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('bookings');

  Stream<List<String>> watchBookedSeats(
    String showtimeId, {
    bool includeBookings = false,
  }) {
    final cleanId = showtimeId.trim();
    if (cleanId.isEmpty) {
      return Stream.value(const <String>[]);
    }
    final showtimeStream = _db
        .collection('showtimes')
        .doc(cleanId)
        .snapshots();

    if (!includeBookings) {
      return showtimeStream.map(
        (doc) => _stringList(doc.data()?['bookedSeats']),
      );
    }

    final bookingsStream = _bookings
        .where('showtimeId', isEqualTo: showtimeId)
        .snapshots();

    return Stream.multi((controller) {
      var fromShowtime = <String>[];
      var fromBookings = <String>[];

      void emit() {
        controller.add({...fromShowtime, ...fromBookings}.toList());
      }

      final showtimeSub = showtimeStream.listen((doc) {
        fromShowtime = _stringList(doc.data()?['bookedSeats']);
        emit();
      }, onError: controller.addError);
      final bookingSub = bookingsStream.listen((snap) {
        fromBookings = snap.docs
            .expand((doc) => _stringList(doc.data()['seats']))
            .toList();
        emit();
      }, onError: controller.addError);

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
    return _bookings.snapshots().map((snap) {
      final bookings = snap.docs
          .map((doc) => BookingModel.fromMap(doc.id, doc.data()))
          .toList();
      bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return bookings;
    });
  }

  Future<BookingModel> bookSeats({
    required String showtimeId,
    required String userId,
    required List<String> selectedSeats,
    required BookingModel bookingData,
  }) async {
    if (userId.isEmpty || selectedSeats.isEmpty) {
      throw Exception('Select at least one seat before booking');
    }

    final seats = selectedSeats.toSet().toList()..sort();
    final showtimeRef = _db.collection('showtimes').doc(showtimeId);
    final bookingRef = _bookings.doc();

    await _db.runTransaction((transaction) async {
      final showSnap = await transaction.get(showtimeRef);
      if (!showSnap.exists) {
        throw Exception('This showtime is no longer available');
      }

      final showtimeDate = _asDateTime(showSnap.data()?['dateTime']);
      if (showtimeDate.isBefore(DateTime.now().subtract(const Duration(hours: 3)))) {
        throw Exception('This showtime has already ended');
      }

      final stored = _stringList(showSnap.data()?['bookedSeats']).toSet();
      for (final seat in seats) {
        if (stored.contains(seat)) {
          throw Exception('Seat $seat was just booked. Please choose another.');
        }
      }

      transaction.update(showtimeRef, {
        'bookedSeats': [...stored, ...seats],
      });
      transaction.set(bookingRef, {
        ...bookingData.toMap(),
        'userId': userId,
        'showtimeId': showtimeId,
        'seats': seats,
      });
    });

    return bookingData.copyWith(id: bookingRef.id);
  }

  Future<void> cancelBooking(
    BookingModel booking, {
    String? requestingUserId,
  }) async {
    if (booking.id.isEmpty) {
      throw Exception('This booking cannot be cancelled');
    }
    if (booking.showtimeDateTime.isBefore(DateTime.now().subtract(const Duration(hours: 3)))) {
      throw Exception('Past showtimes cannot be cancelled');
    }

    final showtimeRef = _db.collection('showtimes').doc(booking.showtimeId);
    final bookingRef = _bookings.doc(booking.id);

    await _db.runTransaction((transaction) async {
      final bookingSnap = await transaction.get(bookingRef);
      if (!bookingSnap.exists) {
        throw Exception('This booking was already cancelled');
      }
      if (requestingUserId != null &&
          bookingSnap.data()?['userId'] != requestingUserId) {
        throw Exception('This booking belongs to another account');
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

  static DateTime _asDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  List<String> _stringList(dynamic value) {
    if (value is Iterable) return value.map((item) => item.toString()).toList();
    return [];
  }
}
