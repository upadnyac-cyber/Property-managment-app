import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

class BillScreen extends StatelessWidget {
  final String bookingId;

  const BillScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final booking = provider.bookings.firstWhere((b) => b.id == bookingId);
    final fmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Final Bill'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          const Icon(Icons.hotel, size: 40, color: Color(0xFF1A237E)),
                          const Text('INVOICE',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2)),
                          const SizedBox(height: 4),
                          Text('Booking: ${booking.id.substring(0, 8).toUpperCase()}',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    _Row('Guest', booking.guestName),
                    _Row('Phone', booking.guestPhone),
                    _Row('Room', booking.displayRoom),
                    _Row('Check-in', fmt.format(booking.checkIn)),
                    _Row('Check-out', fmt.format(booking.checkOut)),
                    const Divider(height: 24),
                    const Text('Room Charges',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    _Row(
                      '${booking.nights} night(s) × ₹${booking.roomPricePerNight.toStringAsFixed(0)}',
                      '₹${booking.roomCharge.toStringAsFixed(0)}',
                    ),
                    if (booking.foodOrders.isNotEmpty) ...[
                      const Divider(height: 24),
                      const Text('Food & Beverages',
                          style:
                              TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 8),
                      ...booking.foodOrders.map((o) => _Row(
                            '${o.quantity}x ${o.item.name}',
                            '₹${o.total.toStringAsFixed(0)}',
                          )),
                    ],
                    if (booking.customCharges.isNotEmpty) ...[
                      const Divider(height: 24),
                      const Text('Other Charges',
                          style:
                              TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 8),
                      ...booking.customCharges.map((c) => _Row(
                            c.label,
                            '₹${c.amount.toStringAsFixed(0)}',
                          )),
                    ],
                    const Divider(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A237E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('GRAND TOTAL',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          Text(
                            '₹${booking.grandTotal.toStringAsFixed(0)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Colors.grey[700]))),
          Text(value),
        ],
      ),
    );
  }
}
