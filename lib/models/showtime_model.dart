import 'package:cloud_firestore/cloud_firestore.dart';

class ShowtimeModel {
  final String id;
  final String movieId;
  final String movieTitle; // بنخزن الاسم عشان نسهل العرض
  final String cinemaId;
  final String cinemaName;
  final String hallId;
  final String hallName;
  final DateTime dateTime; // التاريخ والوقت مع بعض
  final double price;

  const ShowtimeModel({
    this.id = '',
    required this.movieId,
    required this.movieTitle,
    required this.cinemaId,
    required this.cinemaName,
    required this.hallId,
    required this.hallName,
    required this.dateTime,
    required this.price,
  });

  factory ShowtimeModel.fromMap(String id, Map<String, dynamic> map) {
    return ShowtimeModel(
      id: id,
      movieId: map['movieId'] ?? '',
      movieTitle: map['movieTitle'] ?? '',
      cinemaId: map['cinemaId'] ?? '',
      cinemaName: map['cinemaName'] ?? '',
      hallId: map['hallId'] ?? '',
      hallName: map['hallName'] ?? '',
      dateTime: (map['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      price: (map['price'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'movieTitle': movieTitle,
      'cinemaId': cinemaId,
      'cinemaName': cinemaName,
      'hallId': hallId,
      'hallName': hallName,
      'dateTime': Timestamp.fromDate(dateTime),
      'price': price,
    };
  }
}
