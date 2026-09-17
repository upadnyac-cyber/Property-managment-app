import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/room.dart';
import '../models/food_item.dart';
import '../models/booking.dart';

class AppProvider extends ChangeNotifier {
  final _uuid = const Uuid();

  final List<Room> _rooms = [
    Room(id: 'R101', name: 'Room 101', type: RoomType.standard, pricePerNight: 1500),
    Room(id: 'R102', name: 'Room 102', type: RoomType.standard, pricePerNight: 1500),
    Room(id: 'R201', name: 'Room 201', type: RoomType.deluxe, pricePerNight: 2500),
    Room(id: 'R202', name: 'Room 202', type: RoomType.deluxe, pricePerNight: 2500),
    Room(id: 'R301', name: 'Room 301', type: RoomType.suite, pricePerNight: 4000),
    Room(id: 'R302', name: 'Room 302', type: RoomType.suite, pricePerNight: 4000),
  ];

  final List<FoodItem> _foodItems = [
    const FoodItem(id: 'f1', name: 'Masala Chai', category: 'Beverages', price: 40),
    const FoodItem(id: 'f2', name: 'Coffee', category: 'Beverages', price: 60),
    const FoodItem(id: 'f3', name: 'Fresh Juice', category: 'Beverages', price: 80),
    const FoodItem(id: 'f4', name: 'Mineral Water', category: 'Beverages', price: 30),
    const FoodItem(id: 'f5', name: 'Poha', category: 'Breakfast', price: 80),
    const FoodItem(id: 'f6', name: 'Idli Sambhar', category: 'Breakfast', price: 100),
    const FoodItem(id: 'f7', name: 'Paratha', category: 'Breakfast', price: 120),
    const FoodItem(id: 'f8', name: 'Dal Rice', category: 'Meals', price: 150),
    const FoodItem(id: 'f9', name: 'Paneer Curry', category: 'Meals', price: 200),
    const FoodItem(id: 'f10', name: 'Chicken Curry', category: 'Meals', price: 250),
    const FoodItem(id: 'f11', name: 'Veg Biryani', category: 'Meals', price: 180),
    const FoodItem(id: 'f12', name: 'Gulab Jamun', category: 'Desserts', price: 60),
  ];

  final List<Booking> _bookings = [];

  List<Room> get rooms => List.unmodifiable(_rooms);
  List<FoodItem> get foodItems => List.unmodifiable(_foodItems);
  List<Booking> get bookings => List.unmodifiable(_bookings);

  List<Booking> get activeBookings =>
      _bookings.where((b) => !b.isCheckedOut).toList();

  List<String> get foodCategories =>
      _foodItems.map((f) => f.category).toSet().toList();

  List<FoodItem> itemsByCategory(String category) =>
      _foodItems.where((f) => f.category == category).toList();

  bool isRoomAvailable(
    String roomId,
    DateTime checkIn,
    DateTime checkOut, {
    String? excludeBookingId,
    String? splitPart,
  }) {
    final overlapping = _bookings.where((b) {
      if (b.isCheckedOut) return false;
      if (excludeBookingId != null && b.id == excludeBookingId) return false;
      if (b.roomId != roomId) return false;
      // Check overlap
      final overlap = b.checkIn.isBefore(checkOut) && b.checkOut.isAfter(checkIn);
      if (!overlap) return false;
      // If both are split, only conflict on same part
      if (splitPart != null && b.splitPart != null) {
        return b.splitPart == splitPart;
      }
      return true;
    });
    return overlapping.isEmpty;
  }

  List<Room> availableRooms(DateTime checkIn, DateTime checkOut) {
    return _rooms.where((r) {
      if (r.isSplit) {
        final aFree = isRoomAvailable(r.id, checkIn, checkOut, splitPart: 'A');
        final bFree = isRoomAvailable(r.id, checkIn, checkOut, splitPart: 'B');
        return aFree || bFree;
      }
      return isRoomAvailable(r.id, checkIn, checkOut);
    }).toList();
  }

  void splitRoom(String roomId) {
    final room = _rooms.firstWhere((r) => r.id == roomId);
    room.isSplit = !room.isSplit;
    notifyListeners();
  }

  Booking createBooking({
    required String roomId,
    required String guestName,
    required String guestPhone,
    required DateTime checkIn,
    required DateTime checkOut,
    String? splitPart,
  }) {
    final room = _rooms.firstWhere((r) => r.id == roomId);
    final price = splitPart != null ? room.pricePerNight / 2 : room.pricePerNight;

    final booking = Booking(
      id: _uuid.v4(),
      roomId: roomId,
      guestName: guestName,
      guestPhone: guestPhone,
      checkIn: checkIn,
      checkOut: checkOut,
      roomPricePerNight: price,
      splitPart: splitPart,
    );
    _bookings.add(booking);
    notifyListeners();
    return booking;
  }

  void addFoodOrder(String bookingId, FoodItem item) {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    final existing = booking.foodOrders.where((o) => o.item.id == item.id);
    if (existing.isNotEmpty) {
      existing.first.quantity++;
    } else {
      booking.foodOrders.add(OrderedItem(item: item));
    }
    notifyListeners();
  }

  void removeFoodOrder(String bookingId, String itemId) {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    final idx = booking.foodOrders.indexWhere((o) => o.item.id == itemId);
    if (idx == -1) return;
    if (booking.foodOrders[idx].quantity > 1) {
      booking.foodOrders[idx].quantity--;
    } else {
      booking.foodOrders.removeAt(idx);
    }
    notifyListeners();
  }

  void addCustomCharge(String bookingId, String label, double amount) {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    booking.customCharges.add(
      CustomCharge(id: _uuid.v4(), label: label, amount: amount),
    );
    notifyListeners();
  }

  void checkOut(String bookingId) {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    booking.isCheckedOut = true;
    notifyListeners();
  }
}
