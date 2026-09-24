import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/booking.dart';
import 'food_menu_screen.dart';
import 'bill_screen.dart';

class BookingDetailScreen extends StatelessWidget {
  final String bookingId;

  const BookingDetailScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final booking = provider.bookings.firstWhere((b) => b.id == bookingId);
    final fmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(booking.guestName),
        backgroundColor: const Color(0xFF00695C),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'View Bill',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BillScreen(bookingId: bookingId)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InfoCard(booking: booking, fmt: fmt),
            const SizedBox(height: 16),
            _FoodSection(booking: booking, bookingId: bookingId),
            const SizedBox(height: 16),
            _CustomChargesSection(booking: booking, bookingId: bookingId),
            const SizedBox(height: 16),
            _TotalCard(booking: booking),
            const SizedBox(height: 16),
            if (!booking.isCheckedOut)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Check Out'),
                        content: Text(
                            'Check out ${booking.guestName}? Total: ₹${booking.grandTotal.toStringAsFixed(0)}'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel')),
                          TextButton(
                            onPressed: () async {
                              await provider.checkOut(bookingId);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (!context.mounted) return;
                              Navigator.pop(context);
                            },
                            child: const Text('Check Out'),
                          ),
                        ],
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Check Out Guest', style: TextStyle(fontSize: 16)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Booking booking;
  final DateFormat fmt;

  const _InfoCard({required this.booking, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            _Row('Room', booking.displayRoom),
            _Row('Guest', booking.guestName),
            _Row('Phone', booking.guestPhone),
            _Row('Check-in', fmt.format(booking.checkIn)),
            _Row('Check-out', fmt.format(booking.checkOut)),
            _Row('Nights', '${booking.nights}'),
            _Row('Rate', '₹${booking.roomPricePerNight.toStringAsFixed(0)}/night'),
            _Row('Room Charge', '₹${booking.roomCharge.toStringAsFixed(0)}', bold: true),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _Row(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}

class _FoodSection extends StatelessWidget {
  final Booking booking;
  final String bookingId;

  const _FoodSection({required this.booking, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Food Orders',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => FoodMenuScreen(bookingId: bookingId)),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
            if (booking.foodOrders.isEmpty)
              const Text('No food orders yet', style: TextStyle(color: Colors.grey)),
            ...booking.foodOrders.map((o) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        onPressed: () =>
                            provider.removeFoodOrder(bookingId, o.item.id),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 4),
                      Text('${o.quantity}x',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(o.item.name)),
                      Text('₹${o.total.toStringAsFixed(0)}'),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        onPressed: () =>
                            provider.addFoodOrder(bookingId, o.item),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                )),
            if (booking.foodOrders.isNotEmpty) ...[
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Food Total',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('₹${booking.foodTotal.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CustomChargesSection extends StatelessWidget {
  final Booking booking;
  final String bookingId;

  const _CustomChargesSection(
      {required this.booking, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Custom Charges',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () => _showAddCharge(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
            if (booking.customCharges.isEmpty)
              const Text('No custom charges', style: TextStyle(color: Colors.grey)),
            ...booking.customCharges.map((c) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.label),
                      Text('₹${c.amount.toStringAsFixed(0)}'),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void _showAddCharge(BuildContext context) {
    final labelCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final provider = context.read<AppProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add Custom Charge',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                  labelText: 'Label', border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              decoration: const InputDecoration(
                  labelText: 'Amount (₹)', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final label = labelCtrl.text.trim();
                      final amount = double.tryParse(amountCtrl.text) ?? 0;
                      if (label.isNotEmpty && amount > 0) {
                        provider.addCustomCharge(bookingId, label, amount);
                        Navigator.pop(ctx);
                      }
                    },
                    child: const Text('Add'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final Booking booking;

  const _TotalCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1A237E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Grand Total',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            Text('₹${booking.grandTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
