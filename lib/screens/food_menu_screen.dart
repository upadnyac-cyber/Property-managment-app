import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/food_item.dart';

class FoodMenuScreen extends StatefulWidget {
  final String bookingId;

  const FoodMenuScreen({super.key, required this.bookingId});

  @override
  State<FoodMenuScreen> createState() => _FoodMenuScreenState();
}

class _FoodMenuScreenState extends State<FoodMenuScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  late List<String> _categories;

  @override
  void initState() {
    super.initState();
    _categories = context.read<AppProvider>().foodCategories;
    _tabCtrl = TabController(length: _categories.length, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final booking = provider.bookings.firstWhere((b) => b.id == widget.bookingId);
    final cartTotal = booking.foodTotal;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Menu'),
        backgroundColor: const Color(0xFF00695C),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: _categories.map((c) => Tab(text: c)).toList(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: _categories.map((cat) {
                final items = provider.itemsByCategory(cat);
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (ctx, i) => _FoodTile(
                    item: items[i],
                    bookingId: widget.bookingId,
                    booking: booking,
                  ),
                );
              }).toList(),
            ),
          ),
          if (cartTotal > 0)
            Container(
              color: const Color(0xFF00695C),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${booking.foodOrders.fold(0, (s, o) => s + o.quantity)} item(s)',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'Cart: ₹${cartTotal.toStringAsFixed(0)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FoodTile extends StatelessWidget {
  final FoodItem item;
  final String bookingId;
  final dynamic booking;

  const _FoodTile(
      {required this.item, required this.bookingId, required this.booking});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final ordered = booking.foodOrders
        .where((o) => o.item.id == item.id)
        .toList();
    final qty = ordered.isEmpty ? 0 : ordered.first.quantity;

    return ListTile(
      title: Text(item.name),
      subtitle: Text('₹${item.price.toStringAsFixed(0)}'),
      trailing: qty == 0
          ? ElevatedButton(
              onPressed: () => provider.addFoodOrder(bookingId, item),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                  foregroundColor: Colors.white),
              child: const Text('ADD'),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle),
                  onPressed: () => provider.removeFoodOrder(bookingId, item.id),
                  color: const Color(0xFF00695C),
                ),
                Text('$qty',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle),
                  onPressed: () => provider.addFoodOrder(bookingId, item),
                  color: const Color(0xFF00695C),
                ),
              ],
            ),
    );
  }
}
