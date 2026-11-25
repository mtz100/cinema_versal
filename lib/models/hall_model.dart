class HallModel {
  final String id;
  final String cinemaId;
  final String name; // اسم الصالة (مثلاً: Hall 1)
  final int totalSeats; // إجمالي المقاعد (مثلاً: 50)
  final int rows; // عدد الصفوف
  final int seatsPerRow; // عدد المقاعد في الصف

  const HallModel({
    this.id = '',
    required this.cinemaId,
    required this.name,
    required this.totalSeats,
    required this.rows,
    required this.seatsPerRow,
  });

  factory HallModel.fromMap(String id, Map<String, dynamic> map) {
    return HallModel(
      id: id,
      cinemaId: map['cinemaId'] ?? '',
      name: map['name'] ?? '',
      totalSeats: (map['totalSeats'] ?? 0).toInt(),
      rows: (map['rows'] ?? 0).toInt(),
      seatsPerRow: (map['seatsPerRow'] ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cinemaId': cinemaId,
      'name': name,
      'totalSeats': totalSeats,
      'rows': rows,
      'seatsPerRow': seatsPerRow,
    };
  }
}
