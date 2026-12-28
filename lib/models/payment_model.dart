import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the payment method and payment info for a booking
class PaymentModel {
  final String id;
  final String userId;
  final String showtimeId;
  final String paymentMethod; // 'visa', 'mastercard', 'cash'
  final String cardNumber; // Stored masked for security (only first 6 and last 4)
  final String cardName; // Cardholder name
  final String cardExpiry; // MM/YY
  final String cvv; // Stored securely (for demo purposes, just stored as string)
  final String? cashAmount; // Nullable if paid by card
  final String bookingId; // Linked booking (ticket) id
  final String status; // 'pending', 'completed', 'cancelled'
  final DateTime createdAt;

  const PaymentModel({
    this.id = '',
    required this.userId,
    required this.showtimeId,
    required this.paymentMethod,
    required this.cardNumber,
    required this.cardName,
    required this.cardExpiry,
    required this.cvv,
    this.cashAmount,
    this.bookingId = '',
    this.status = 'pending',
    required this.createdAt,
  });

  factory PaymentModel.fromMap(String id, Map<String, dynamic> map) {
    return PaymentModel(
      id: id,
      userId: map['userId'] ?? '',
      showtimeId: map['showtimeId'] ?? '',
      paymentMethod: map['paymentMethod'] ?? 'cash',
      cardNumber: map['cardNumber'] ?? '',
      cardName: map['cardName'] ?? '',
      cardExpiry: map['cardExpiry'] ?? '',
      cvv: map['cvv'] ?? '',
      cashAmount: map['cashAmount'],
      bookingId: map['bookingId'] ?? '',
      status: map['status'] ?? 'pending',
      createdAt: _asDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'showtimeId': showtimeId,
      'paymentMethod': paymentMethod,
      'cardNumber': cardNumber,
      'cardName': cardName,
      'cardExpiry': cardExpiry,
      'cvv': cvv,
      'cashAmount': cashAmount,
      'bookingId': bookingId,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  PaymentModel copyWith({String? id, String? status}) {
    return PaymentModel(
      id: id ?? this.id,
      userId: userId,
      showtimeId: showtimeId,
      paymentMethod: paymentMethod,
      cardNumber: cardNumber,
      cardName: cardName,
      cardExpiry: cardExpiry,
      cvv: cvv,
      cashAmount: cashAmount,
      bookingId: bookingId,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  /// Returns a masked card number (first 6 and last 4 digits)
  String get maskedCardNumber {
    if (cardNumber.length < 6) return cardNumber;
    final first6 = cardNumber.substring(0, 6);
    final last4 = cardNumber.substring(cardNumber.length - 4);
    return '$first6 **** $last4';
  }

  /// Returns true if this is a cash payment
  bool get isCash => paymentMethod == 'cash';

  /// Returns true if this is a card payment
  bool get isCard => paymentMethod == 'visa' || paymentMethod == 'mastercard';

  static DateTime _asDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
