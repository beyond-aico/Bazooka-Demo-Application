import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AssistantService {
  // IMPORTANT:
  // - Android emulator → use 10.0.2.2 instead of localhost
  // - iOS simulator → localhost is fine
  static const String _host = String.fromEnvironment(
    'ASSISTANT_BASE',
    defaultValue: 'http://172.20.10.4:5001', //192.168.1.5 // 172.20.10.4
  );
  static const String _projectId = 'dummyapp-b2704'; 
  static const String _region = 'us-central1';

  Uri _driveUri() => Uri.parse(
      '$_host/$_projectId/$_region/api/assistant/drive');

Future<Map<String, dynamic>> sendMessage({
  required String message,
  String userId = 'dev-user',
  Map<String, dynamic>? extra,
}) async {
  final body = {
    'message': message,
    // بدل userId المنفصل، ابعت user: { id: ... } زي Postman
    'user': {'id': userId},
    ...?extra,
  };
    debugPrint(jsonEncode(body)); 

  final r = await http.post(_driveUri(), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
                      .timeout(const Duration(seconds: 8));
  

  if (r.statusCode < 200 || r.statusCode >= 300) {
    throw Exception('Assistant failed: ${r.statusCode} ${r.body}');
  }
  return jsonDecode(r.body) as Map<String, dynamic>;
}

}
