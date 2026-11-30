import 'package:cloud_firestore/cloud_firestore.dart';

class ShowtimeModel {
  final String id;
  final String movieId;
  final String movieTitle;
  final String cinemaId;
  final String cinemaName;
  final String hallId;
  final String hallName;
  final DateTime dateTime;
  final double price;
  final List<String> bookedSeats;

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
    this.bookedSeats = const [],
  });

  bool get isPast => dateTime.isBefore(DateTime.now());

  int get seatsTaken => bookedSeats.length;

  factory ShowtimeModel.fromMap(String id, Map<String, dynamic> map) {
    return ShowtimeModel(
      id: id,
      movieId: _asString(map['movieId']),
      movieTitle: _asString(map['movieTitle']),
      cinemaId: _asString(map['cinemaId']),
      cinemaName: _asString(map['cinemaName']),
      hallId: _asString(map['hallId']),
      hallName: _asString(map['hallName']),
      dateTime: _asDateTime(map['dateTime']),
      price: _asDouble(map['price']),
      bookedSeats: _asStringList(map['bookedSeats']),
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
      'bookedSeats': bookedSeats,
    };
  }

  ShowtimeModel copyWith({
    String? id,
    String? movieId,
    String? movieTitle,
    String? cinemaId,
    String? cinemaName,
    String? hallId,
    String? hallName,
    DateTime? dateTime,
    double? price,
    List<String>? bookedSeats,
  }) {
    return ShowtimeModel(
      id: id ?? this.id,
      movieId: movieId ?? this.movieId,
      movieTitle: movieTitle ?? this.movieTitle,
      cinemaId: cinemaId ?? this.cinemaId,
      cinemaName: cinemaName ?? this.cinemaName,
      hallId: hallId ?? this.hallId,
      hallName: hallName ?? this.hallName,
      dateTime: dateTime ?? this.dateTime,
      price: price ?? this.price,
      bookedSeats: bookedSeats ?? this.bookedSeats,
    );
  }

  static String _asString(dynamic value) => value?.toString() ?? '';

  /// Firestore may store ticket prices as int, double, or a numeric string.
  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0;
    return 0;
  }

  /// Accepts a Firestore Timestamp, DateTime, epoch millis, or ISO string.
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

  static List<String> _asStringList(dynamic value) {
    if (value is Iterable) {
      return value.map((item) => item.toString()).toList();
    }
    return const [];
  }
}
