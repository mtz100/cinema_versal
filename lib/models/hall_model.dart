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
    final rawTotal = (map['totalSeats'] ?? 0).toInt();
    final rawRows = (map['rows'] ?? 0).toInt();
    final rawSeats = (map['seatsPerRow'] ?? 0).toInt();

    final totalSeats = rawTotal > 0 ? rawTotal : 50;
    final rows = rawRows > 0 ? rawRows : (totalSeats / 10).ceil().clamp(1, 26);
    final seatsPerRow = rawSeats > 0 ? rawSeats : (totalSeats / rows).ceil().clamp(1, 20);

    return HallModel(
      id: id,
      cinemaId: map['cinemaId'] ?? '',
      name: (map['name'] ?? '').toString().trim().isNotEmpty
          ? map['name'].toString().trim()
          : 'Standard Hall',
      totalSeats: totalSeats,
      rows: rows,
      seatsPerRow: seatsPerRow,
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
