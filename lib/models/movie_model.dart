import 'package:cloud_firestore/cloud_firestore.dart';

class MovieModel {
  static const String statusNowShowing = 'now_showing';
  static const String statusComingSoon = 'coming_soon';

  final String id;
  final String title;
  final String description;
  final String genre;
  final int duration; // minutes
  final double rating; // 0 - 10
  final double price;
  final String posterUrl;
  final String coverUrl;
  final String trailerUrl;
  final String releaseStatus; // 'now_showing' or 'coming_soon'
  final bool isFeatured;
  final bool isPopular;
  final DateTime? createdAt;

  const MovieModel({
    this.id = '',
    required this.title,
    required this.description,
    required this.genre,
    required this.duration,
    required this.rating,
    required this.price,
    required this.posterUrl,
    this.coverUrl = '',
    this.trailerUrl = '',
    this.releaseStatus = statusNowShowing,
    this.isFeatured = false,
    this.isPopular = false,
    this.createdAt,
  });

  bool get hasTrailer => trailerUrl.trim().isNotEmpty;
  bool get hasCover => coverUrl.trim().isNotEmpty;
  String get displayCoverUrl => hasCover ? coverUrl.trim() : posterUrl;
  bool get isComingSoon => releaseStatus == statusComingSoon;
  bool get isNowShowing => !isComingSoon;

  static String _parseReleaseStatus(dynamic raw) {
    final value = (raw ?? '').toString().trim().toLowerCase();
    if (value == statusComingSoon ||
        value == 'comingsoon' ||
        value == 'coming soon') {
      return statusComingSoon;
    }
    return statusNowShowing;
  }

  factory MovieModel.fromMap(String id, Map<String, dynamic> map) {
    return MovieModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      genre: map['genre'] ?? '',
      duration: (map['duration'] ?? 0).toInt(),
      rating: (map['rating'] ?? 0).toDouble(),
      price: (map['price'] ?? 0).toDouble(),
      posterUrl: map['posterUrl'] ?? '',
      coverUrl: (map['coverUrl'] ?? '').toString(),
      trailerUrl: (map['trailerUrl'] ?? '').toString(),
      releaseStatus: _parseReleaseStatus(map['releaseStatus']),
      isFeatured: map['isFeatured'] ?? false,
      isPopular: map['isPopular'] ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'genre': genre,
      'duration': duration,
      'rating': rating,
      'price': price,
      'posterUrl': posterUrl,
      'coverUrl': coverUrl,
      'trailerUrl': trailerUrl,
      'releaseStatus': releaseStatus,
      'isFeatured': isFeatured,
      'isPopular': isPopular,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
