import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/booking.dart';
import 'booking_detail_screen.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final active = provider.activeBookings;
    final fmt = DateFormat('dd MMM');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Bookings'),
        backgroundColor: const Color(0xFF00695C),
        foregroundColor: Colors.white,
      ),
      body: active.isEmpty
          ? const Center(child: Text('No active bookings'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: active.length,
              itemBuilder: (context, i) {
                final b = active[i];
                return _BookingTile(booking: b, fmt: fmt);
              },
            ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  final Booking booking;
  final DateFormat fmt;

  const _BookingTile({required this.booking, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingDetailScreen(bookingId: booking.id),
          ),
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF00695C),
          child: Text(
            booking.displayRoom,
            style: const TextStyle(color: Colors.white, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ),
        title: Text(booking.guestName,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            '${fmt.format(booking.checkIn)} → ${fmt.format(booking.checkOut)} · ${booking.nights} night(s)'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('₹${booking.grandTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15)),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
