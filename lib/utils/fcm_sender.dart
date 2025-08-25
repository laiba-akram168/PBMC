import 'dart:convert';
import 'package:http/http.dart' as http;

/// Calls your HTTPS Cloud Function (Node.js) that wraps FCM v1 send
class FcmSender {
  static const String _functionBase =
      'https://asia-south1-pbmc-fd391.cloudfunctions.net';

  static Future<bool> sendToToken({
    required String token,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    final url = Uri.parse('$_functionBase/sendFcmMessage');
    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'token': token,
        'title': title,
        'body': body,
        'data': data ?? {},
      }),
    );
    if (res.statusCode == 200) return true;
    // IMPORTANT: don't escape interpolation so you can see real error payloads
    print('Failed to send notification: ${res.statusCode} ${res.body}');
    return false;
  }
}