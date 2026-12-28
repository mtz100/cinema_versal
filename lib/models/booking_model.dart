import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String userId;
  final String showtimeId;
  final String movieTitle;
  final String cinemaName;
  final String hallName;
  final DateTime showtimeDateTime;
  final List<String> seats; // زي ["A1", "A2"]
  final double totalPrice;
  final DateTime createdAt;

  const BookingModel({
    this.id = '',
    required this.userId,
    required this.showtimeId,
    required this.movieTitle,
    required this.cinemaName,
    required this.hallName,
    required this.showtimeDateTime,
    required this.seats,
    required this.totalPrice,
    required this.createdAt,
  });

  factory BookingModel.fromMap(String id, Map<String, dynamic> map) {
    return BookingModel(
      id: id,
      userId: map['userId'] ?? '',
      showtimeId: map['showtimeId'] ?? '',
      movieTitle: map['movieTitle'] ?? '',
      cinemaName: map['cinemaName'] ?? '',
      hallName: map['hallName'] ?? '',
      showtimeDateTime: _asDateTime(map['showtimeDateTime']),
      seats: _asStringList(map['seats']),
      totalPrice: _asDouble(map['totalPrice']),
      createdAt: _asDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'showtimeId': showtimeId,
      'movieTitle': movieTitle,
      'cinemaName': cinemaName,
      'hallName': hallName,
      'showtimeDateTime': Timestamp.fromDate(showtimeDateTime),
      'seats': seats,
      'totalPrice': totalPrice,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  BookingModel copyWith({String? id}) {
    return BookingModel(
      id: id ?? this.id,
      userId: userId,
      showtimeId: showtimeId,
      movieTitle: movieTitle,
      cinemaName: cinemaName,
      hallName: hallName,
      showtimeDateTime: showtimeDateTime,
      seats: seats,
      totalPrice: totalPrice,
      createdAt: createdAt,
    );
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static DateTime _asDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  static List<String> _asStringList(dynamic value) {
    if (value is Iterable) return value.map((item) => item.toString()).toList();
    return const [];
  }
}
