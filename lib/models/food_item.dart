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
}

class OrderedItem {
  final FoodItem item;
  int quantity;

  OrderedItem({required this.item, this.quantity = 1});

  double get total => item.price * quantity;
}
