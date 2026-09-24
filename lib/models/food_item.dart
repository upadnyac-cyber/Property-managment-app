import 'package:cloud_firestore/cloud_firestore.dart';

class FoodItem {
  final String id;
  final String name;
  final String category;
  final double price;

  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
  });

  factory FoodItem.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FoodItem(
      id: doc.id,
      name: d['name'] as String,
      category: d['category'] as String,
      price: (d['price'] as num).toDouble(),
    );
  }

  factory FoodItem.fromMap(String id, Map<String, dynamic> d) => FoodItem(
        id: id,
        name: d['name'] as String,
        category: d['category'] as String,
        price: (d['price'] as num).toDouble(),
      );

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'category': category,
        'price': price,
      };

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'price': price,
      };
}

class OrderedItem {
  final FoodItem item;
  int quantity;

  OrderedItem({required this.item, this.quantity = 1});

  double get total => item.price * quantity;

  factory OrderedItem.fromMap(Map<String, dynamic> d) => OrderedItem(
        item: FoodItem.fromMap(d['id'] as String, d),
        quantity: d['quantity'] as int? ?? 1,
      );

  Map<String, dynamic> toMap() => {
        ...item.toMap(),
        'quantity': quantity,
      };
}
