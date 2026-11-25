class CinemaModel {
  final String id;
  final String name; // اسم السينما (مثلاً: سينما مول مصر)
  final String city; // المحافظة (مثلاً: القاهرة)
  final String area; // المنطقة (مثلاً: التجمع الخامس)

  const CinemaModel({
    this.id = '',
    required this.name,
    required this.city,
    required this.area,
  });

  factory CinemaModel.fromMap(String id, Map<String, dynamic> map) {
    return CinemaModel(
      id: id,
      name: map['name'] ?? '',
      city: map['city'] ?? '',
      area: map['area'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {'name': name, 'city': city, 'area': area};
  }
}
