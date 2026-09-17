enum RoomStatus { available, occupied, split }
enum RoomType { standard, deluxe, suite }

class Room {
  final String id;
  final String name;
  final RoomType type;
  final double pricePerNight;
  RoomStatus status;
  bool isSplit;

  Room({
    required this.id,
    required this.name,
    required this.type,
    required this.pricePerNight,
    this.status = RoomStatus.available,
    this.isSplit = false,
  });

  String get typeName => type.name[0].toUpperCase() + type.name.substring(1);
}
