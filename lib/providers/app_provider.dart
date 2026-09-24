import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/room.dart';
import '../models/food_item.dart';
import '../models/booking.dart';

class AppProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  List<Room> _rooms = [];
  List<FoodItem> _foodItems = [];
  List<Booking> _bookings = [];
  bool _loading = true;

  StreamSubscription? _roomsSub;
  StreamSubscription? _foodSub;
  StreamSubscription? _bookingsSub;

  List<Room> get rooms => List.unmodifiable(_rooms);
  List<FoodItem> get foodItems => List.unmodifiable(_foodItems);
  List<Booking> get bookings => List.unmodifiable(_bookings);
  bool get loading => _loading;

  List<Booking> get activeBookings =>
      _bookings.where((b) => !b.isCheckedOut).toList();

  List<String> get foodCategories =>
      _foodItems.map((f) => f.category).toSet().toList();

  List<FoodItem> itemsByCategory(String category) =>
      _foodItems.where((f) => f.category == category).toList();

  AppProvider() {
    _subscribeAll();
  }

  void _subscribeAll() {
    _roomsSub = _db.collection('rooms').snapshots().listen((snap) {
      _rooms = snap.docs.map(Room.fromFirestore).toList();
      _checkLoaded();
    });

    _foodSub = _db
        .collection('food_menu')
        .orderBy('category')
        .snapshots()
        .listen((snap) {
      _foodItems = snap.docs.map(FoodItem.fromFirestore).toList();
      _checkLoaded();
    });

    _bookingsSub = _db
        .collection('bookings')
        .orderBy('checkIn', descending: true)
        .snapshots()
        .listen((snap) {
      _bookings = snap.docs.map(Booking.fromFirestore).toList();
      _checkLoaded();
    });
  }

  bool _roomsLoaded = false;
  bool _foodLoaded = false;
  bool _bookingsLoaded = false;

  void _checkLoaded() {
    _roomsLoaded = _rooms.isNotEmpty || _roomsLoaded;
    _foodLoaded = _foodItems.isNotEmpty || _foodLoaded;
    _bookingsLoaded = true; // bookings can be empty initially
    if (_roomsLoaded && _foodLoaded && _bookingsLoaded) {
      _loading = false;
    }
    notifyListeners();
  }

  // ── Availability ──────────────────────────────────────────────────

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
      final overlap =
          b.checkIn.isBefore(checkOut) && b.checkOut.isAfter(checkIn);
      if (!overlap) return false;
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

  // ── Firestore mutations ───────────────────────────────────────────

  Future<void> splitRoom(String roomId) async {
    final room = _rooms.firstWhere((r) => r.id == roomId);
    await _db.collection('rooms').doc(roomId).update({'isSplit': !room.isSplit});
  }

  Future<Booking> createBooking({
    required String roomId,
    required String guestName,
    required String guestPhone,
    required DateTime checkIn,
    required DateTime checkOut,
    String? splitPart,
  }) async {
    final room = _rooms.firstWhere((r) => r.id == roomId);
    final price =
        splitPart != null ? room.pricePerNight / 2 : room.pricePerNight;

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

    await _db
        .collection('bookings')
        .doc(booking.id)
        .set(booking.toFirestore());
    return booking;
  }

  Future<void> addFoodOrder(String bookingId, FoodItem item) async {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    final existing = booking.foodOrders.where((o) => o.item.id == item.id);
    if (existing.isNotEmpty) {
      existing.first.quantity++;
    } else {
      booking.foodOrders.add(OrderedItem(item: item));
    }
    await _db.collection('bookings').doc(bookingId).update({
      'foodOrders': booking.foodOrders.map((o) => o.toMap()).toList(),
    });
  }

  Future<void> removeFoodOrder(String bookingId, String itemId) async {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    final idx = booking.foodOrders.indexWhere((o) => o.item.id == itemId);
    if (idx == -1) return;
    if (booking.foodOrders[idx].quantity > 1) {
      booking.foodOrders[idx].quantity--;
    } else {
      booking.foodOrders.removeAt(idx);
    }
    await _db.collection('bookings').doc(bookingId).update({
      'foodOrders': booking.foodOrders.map((o) => o.toMap()).toList(),
    });
  }

  Future<void> addCustomCharge(
      String bookingId, String label, double amount) async {
    final booking = _bookings.firstWhere((b) => b.id == bookingId);
    booking.customCharges.add(
      CustomCharge(id: _uuid.v4(), label: label, amount: amount),
    );
    await _db.collection('bookings').doc(bookingId).update({
      'customCharges': booking.customCharges.map((c) => c.toMap()).toList(),
    });
  }

  Future<void> checkOut(String bookingId) async {
    await _db
        .collection('bookings')
        .doc(bookingId)
        .update({'isCheckedOut': true});
  }

  // ── Seed initial data (run once on first launch) ──────────────────

  Future<void> seedIfEmpty() async {
    final existing = await _db.collection('rooms').limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final batch = _db.batch();

    final rooms = [
      Room(id: 'R101', name: 'Room 101', type: RoomType.standard, pricePerNight: 1500),
      Room(id: 'R102', name: 'Room 102', type: RoomType.standard, pricePerNight: 1500),
      Room(id: 'R201', name: 'Room 201', type: RoomType.deluxe, pricePerNight: 2500),
      Room(id: 'R202', name: 'Room 202', type: RoomType.deluxe, pricePerNight: 2500),
      Room(id: 'R301', name: 'Room 301', type: RoomType.suite, pricePerNight: 4000),
      Room(id: 'R302', name: 'Room 302', type: RoomType.suite, pricePerNight: 4000),
    ];
    for (final r in rooms) {
      batch.set(_db.collection('rooms').doc(r.id), r.toFirestore());
    }

    final food = [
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
    for (final f in food) {
      batch.set(_db.collection('food_menu').doc(f.id), f.toFirestore());
    }

    await batch.commit();
  }

  @override
  void dispose() {
    _roomsSub?.cancel();
    _foodSub?.cancel();
    _bookingsSub?.cancel();
    super.dispose();
  }
}
