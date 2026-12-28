import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/payment_model.dart';

class PaymentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _payments =>
      _db.collection('payments');

  /// Creates a new payment record and links it to a booking
  Future<PaymentModel> createPayment({
    required String userId,
    required String showtimeId,
    required String paymentMethod,
    required String cardNumber,
    required String cardName,
    required String cardExpiry,
    required String cvv,
    String? cashAmount,
    String bookingId = '',
    String status = 'pending',
  }) async {
    try {
      final paymentRef = _payments.doc();
      final payment = PaymentModel(
        id: paymentRef.id,
        userId: userId,
        showtimeId: showtimeId,
        paymentMethod: paymentMethod,
        cardNumber: cardNumber,
        cardName: cardName,
        cardExpiry: cardExpiry,
        cvv: cvv,
        cashAmount: cashAmount,
        bookingId: bookingId,
        status: status,
        createdAt: DateTime.now(),
      );

      await paymentRef.set(payment.toMap());
      return payment;
    } on FirebaseException catch (e) {
      // Handle permission denied and other Firebase errors
      throw Exception('Payment creation failed: ${e.message ?? e.code}');
    }
  }

  /// Gets a payment by ID
  Future<PaymentModel?> getPaymentById(String paymentId) async {
    final doc = await _payments.doc(paymentId).get();
    if (!doc.exists) return null;
    return PaymentModel.fromMap(doc.id, doc.data()!);
  }

  /// Gets all payments for a showtime
  Stream<List<PaymentModel>> watchPaymentsByShowtime(String showtimeId) {
    return _payments
        .where('showtimeId', isEqualTo: showtimeId)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Gets all payments for a user
  Stream<List<PaymentModel>> watchUserPayments(String userId) {
    return _payments
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Updates payment status
  Future<void> updatePaymentStatus(
    String paymentId,
    String newStatus,
  ) async {
    await _payments.doc(paymentId).update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Links a booking with its payment record (marks payment as completed)
  Future<void> markPaymentCompleted(String paymentId, String bookingId) async {
    await _db.runTransaction((transaction) async {
      final paymentDoc = await transaction.get(_payments.doc(paymentId));
      if (!paymentDoc.exists) {
        throw Exception('Payment not found');
      }

      final bookingDoc = await transaction.get(_db.collection('bookings').doc(bookingId));
      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      transaction.update(paymentDoc.reference, {
        'status': 'completed',
        'bookingId': bookingId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update booking status as well
      transaction.update(bookingDoc.reference, {
        'paymentStatus': 'paid',
        'paymentId': paymentId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Cancels a payment (marks as cancelled)
  Future<void> cancelPayment(String paymentId) async {
    await _payments.doc(paymentId).update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
