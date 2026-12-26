import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/lot.dart';

class ParkingApi {
  ParkingApi({http.Client? client}) : _client = client ?? http.Client();

  static const _endpoint = String.fromEnvironment('PARKING_API_URL');
  final http.Client _client;

  Uri? get _uri {
    if (_endpoint.isNotEmpty) return Uri.parse(_endpoint);
    return kIsWeb ? Uri.base.resolve('/api/parking') : null;
  }

  Future<List<Lot>> fetch() async {
    final uri = _uri;
    if (uri == null) throw StateError('PARKING_API_URL is not set');
    final response =
        await _client.get(uri).timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final lots = [
      for (final row in body['lots'] as List)
        Lot.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
    if (lots.isEmpty) throw const FormatException('no parking rows');
    return lots;
  }
}
