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
      showtimeDateTime:
          (map['showtimeDateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      seats: List<String>.from(map['seats'] ?? []),
      totalPrice: (map['totalPrice'] ?? 0).toDouble(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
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
}
