import 'package:cloud_firestore/cloud_firestore.dart';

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

  factory Room.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Room(
      id: doc.id,
      name: d['name'] as String,
      type: RoomType.values.firstWhere((e) => e.name == d['type'],
          orElse: () => RoomType.standard),
      pricePerNight: (d['pricePerNight'] as num).toDouble(),
      isSplit: d['isSplit'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'type': type.name,
        'pricePerNight': pricePerNight,
        'isSplit': isSplit,
      };
}
