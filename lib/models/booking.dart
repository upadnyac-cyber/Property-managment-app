import 'food_item.dart';

class CustomCharge {
  final String id;
  final String label;
  final double amount;

  CustomCharge({required this.id, required this.label, required this.amount});
}

class Booking {
  final String id;
  final String roomId;
  final String guestName;
  final String guestPhone;
  final DateTime checkIn;
  final DateTime checkOut;
  final double roomPricePerNight;
  final String? splitPart; // 'A' or 'B' if room is split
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

  double get foodTotal =>
      foodOrders.fold(0, (sum, o) => sum + o.total);

  double get customTotal =>
      customCharges.fold(0, (sum, c) => sum + c.amount);

  double get grandTotal => roomCharge + foodTotal + customTotal;

  String get displayRoom => splitPart != null ? '$roomId-$splitPart' : roomId;
}
