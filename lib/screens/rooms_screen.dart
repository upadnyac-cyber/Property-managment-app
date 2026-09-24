import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/room.dart';
import '../providers/app_provider.dart';
import 'booking_form_screen.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  DateTime _checkIn = DateTime.now();
  DateTime _checkOut = DateTime.now().add(const Duration(days: 1));

  final _fmt = DateFormat('dd MMM yyyy');

  Future<void> _pickDate(bool isCheckIn) async {
    final first = isCheckIn ? DateTime.now() : _checkIn.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: isCheckIn ? _checkIn : _checkOut,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isCheckIn) {
        _checkIn = picked;
        if (_checkOut.isBefore(_checkIn.add(const Duration(days: 1)))) {
          _checkOut = _checkIn.add(const Duration(days: 1));
        }
      } else {
        _checkOut = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final available = provider.availableRooms(_checkIn, _checkOut);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rooms'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFF1A237E),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'Check-in',
                    date: _fmt.format(_checkIn),
                    onTap: () => _pickDate(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateButton(
                    label: 'Check-out',
                    date: _fmt.format(_checkOut),
                    onTap: () => _pickDate(false),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('${available.length} room(s) available',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: provider.rooms.length,
              itemBuilder: (context, i) {
                final room = provider.rooms[i];
                return _RoomCard(
                  room: room,
                  checkIn: _checkIn,
                  checkOut: _checkOut,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final String date;
  final VoidCallback onTap;

  const _DateButton({required this.label, required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            Text(date,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Room room;
  final DateTime checkIn;
  final DateTime checkOut;

  const _RoomCard({required this.room, required this.checkIn, required this.checkOut});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final aFree = room.isSplit
        ? provider.isRoomAvailable(room.id, checkIn, checkOut, splitPart: 'A')
        : false;
    final bFree = room.isSplit
        ? provider.isRoomAvailable(room.id, checkIn, checkOut, splitPart: 'B')
        : false;
    final wholeFree =
        !room.isSplit && provider.isRoomAvailable(room.id, checkIn, checkOut);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(room.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Chip(
                  label: Text(room.typeName,
                      style: const TextStyle(fontSize: 11, color: Colors.white)),
                  backgroundColor: _typeColor(room.type),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('₹${room.pricePerNight.toStringAsFixed(0)}/night',
                style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 10),
            Row(
              children: [
                if (!room.isSplit && wholeFree)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingFormScreen(
                            room: room,
                            checkIn: checkIn,
                            checkOut: checkOut,
                          ),
                        ),
                      ),
                      child: const Text('Book'),
                    ),
                  ),
                if (!room.isSplit && !wholeFree)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: null,
                      child: Text('Occupied',
                          style: TextStyle(color: Colors.red[400])),
                    ),
                  ),
                if (room.isSplit) ...[
                  Expanded(
                    child: ElevatedButton(
                      onPressed: aFree
                          ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BookingFormScreen(
                                    room: room,
                                    checkIn: checkIn,
                                    checkOut: checkOut,
                                    splitPart: 'A',
                                  ),
                                ),
                              )
                          : null,
                      child: Text(aFree ? 'Book A' : 'A Taken'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: bFree
                          ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BookingFormScreen(
                                    room: room,
                                    checkIn: checkIn,
                                    checkOut: checkOut,
                                    splitPart: 'B',
                                  ),
                                ),
                              )
                          : null,
                      child: Text(bFree ? 'Book B' : 'B Taken'),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                IconButton(
                  tooltip: room.isSplit ? 'Merge room' : 'Split room',
                  icon: Icon(room.isSplit ? Icons.merge : Icons.call_split),
                  onPressed: () => provider.splitRoom(room.id),
                // fire-and-forget; Firestore stream updates UI
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _typeColor(RoomType type) {
    switch (type) {
      case RoomType.standard:
        return Colors.blueGrey;
      case RoomType.deluxe:
        return Colors.indigo;
      case RoomType.suite:
        return Colors.deepPurple;
    }
  }
}
