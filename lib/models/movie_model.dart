class MovieModel {
  final String id;
  final String title;
  final String description;
  final String genre;
  final int duration; // minutes
  final double rating; // 0 - 10
  final double price;
  final String posterUrl;
  final bool isFeatured;
  final bool isPopular;

  const MovieModel({
    this.id = '',
    required this.title,
    required this.description,
    required this.genre,
    required this.duration,
    required this.rating,
    required this.price,
    required this.posterUrl,
    this.isFeatured = false,
    this.isPopular = false,
  });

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
      isFeatured: map['isFeatured'] ?? false,
      isPopular: map['isPopular'] ?? false,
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
      'isFeatured': isFeatured,
      'isPopular': isPopular,
    };
  }
}
