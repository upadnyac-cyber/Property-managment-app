import 'package:cloud_firestore/cloud_firestore.dart';
import 'food_item.dart';

class CustomCharge {
  final String id;
  final String label;
  final double amount;

  CustomCharge({required this.id, required this.label, required this.amount});

  factory CustomCharge.fromMap(Map<String, dynamic> d) => CustomCharge(
        id: d['id'] as String,
        label: d['label'] as String,
        amount: (d['amount'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'amount': amount};
}

class Booking {
  final String id;
  final String roomId;
  final String guestName;
  final String guestPhone;
  final DateTime checkIn;
  final DateTime checkOut;
  final double roomPricePerNight;
  final String? splitPart;
  List<OrderedItem> foodOrders;
  List<CustomCharge> customCharges;
  bool isCheckedOut;

  Booking({
    required this.id,
    required this.roomId,
    required this.guestName,
    required this.guestPhone,
    required this.checkIn,
    required this.checkOut,
    required this.roomPricePerNight,
    this.splitPart,
    List<OrderedItem>? foodOrders,
    List<CustomCharge>? customCharges,
    this.isCheckedOut = false,
  })  : foodOrders = foodOrders ?? [],
        customCharges = customCharges ?? [];

  int get nights {
    final d = checkOut.difference(checkIn).inDays;
    return d < 1 ? 1 : d;
  }

  double get roomCharge => roomPricePerNight * nights;
  double get foodTotal => foodOrders.fold(0, (s, o) => s + o.total);
  double get customTotal => customCharges.fold(0, (s, c) => s + c.amount);
  double get grandTotal => roomCharge + foodTotal + customTotal;
  String get displayRoom => splitPart != null ? '$roomId-$splitPart' : roomId;

  factory Booking.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Booking(
      id: doc.id,
      roomId: d['roomId'] as String,
      guestName: d['guestName'] as String,
      guestPhone: d['guestPhone'] as String,
      checkIn: (d['checkIn'] as Timestamp).toDate(),
      checkOut: (d['checkOut'] as Timestamp).toDate(),
      roomPricePerNight: (d['roomPricePerNight'] as num).toDouble(),
      splitPart: d['splitPart'] as String?,
      isCheckedOut: d['isCheckedOut'] as bool? ?? false,
      foodOrders: (d['foodOrders'] as List<dynamic>? ?? [])
          .map((e) => OrderedItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      customCharges: (d['customCharges'] as List<dynamic>? ?? [])
          .map((e) => CustomCharge.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'roomId': roomId,
        'guestName': guestName,
        'guestPhone': guestPhone,
        'checkIn': Timestamp.fromDate(checkIn),
        'checkOut': Timestamp.fromDate(checkOut),
        'roomPricePerNight': roomPricePerNight,
        'splitPart': splitPart,
        'isCheckedOut': isCheckedOut,
        'foodOrders': foodOrders.map((o) => o.toMap()).toList(),
        'customCharges': customCharges.map((c) => c.toMap()).toList(),
      };
}
