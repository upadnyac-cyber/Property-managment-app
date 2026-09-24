import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/app_provider.dart';

class AiService {
  static const String _model = 'claude-opus-4-6';
  static const String _apiUrl = 'https://api.anthropic.com/v1/messages';
  static const String _apiKeyPref = 'anthropic_api_key';

  static Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyPref);
  }

  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyPref, key);
  }

  static String buildSystemPrompt(AppProvider p) {
    final now = DateTime.now();
    final rooms = p.rooms.map((r) {
      final status = r.isSplit ? 'split' : (p.activeBookings.any((b) => b.roomId == r.id) ? 'occupied' : 'available');
      return '- ${r.name} (${r.typeName}): ₹${r.pricePerNight}/night, status=$status${r.isSplit ? " (split into A/B at half price)" : ""}';
    }).join('\n');

    final bookings = p.activeBookings.map((b) {
      final food = b.foodOrders.isEmpty
          ? 'none'
          : b.foodOrders.map((o) => '${o.quantity}x${o.item.name}').join(', ');
      return '- ${b.displayRoom}: ${b.guestName} (${b.guestPhone}), in=${b.checkIn.toIso8601String().substring(0, 10)}, out=${b.checkOut.toIso8601String().substring(0, 10)}, food=[$food], grand total=₹${b.grandTotal.toStringAsFixed(0)}';
    }).join('\n');

    final menu = p.foodCategories.map((cat) {
      final items = p.itemsByCategory(cat).map((f) => '${f.name} ₹${f.price}').join(', ');
      return '$cat: $items';
    }).join('\n');

    return '''You are an AI front-desk assistant for a hotel property management system.
Today is ${now.toIso8601String().substring(0, 10)}.

ROOMS:
$rooms

ACTIVE BOOKINGS:
${p.activeBookings.isEmpty ? 'None' : bookings}

FOOD MENU:
$menu

Answer staff questions concisely. Use ₹ for currency. Do not make up data not shown above.''';
  }

  static Future<String> chat({
    required String userMessage,
    required AppProvider provider,
    required List<Map<String, dynamic>> history,
    required String apiKey,
  }) async {
    final messages = [
      ...history,
      {'role': 'user', 'content': userMessage},
    ];

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'max_tokens': 1024,
        'system': buildSystemPrompt(provider),
        'messages': messages,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['content'][0]['text'] as String;
    } else {
      final err = jsonDecode(response.body);
      throw Exception(err['error']?['message'] ?? 'API error ${response.statusCode}');
    }
  }
}
