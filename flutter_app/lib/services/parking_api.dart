import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/guide.dart';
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

  /// 서울 열린데이터광장 한강 행사. 서버에 키가 없거나 실패하면 빈 목록.
  Future<List<ParkEvent>> fetchEvents() async {
    final base = _uri;
    if (base == null) return const [];
    try {
      final response = await _client
          .get(base.resolve('/api/events'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return const [];
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return [
        for (final e in body['events'] as List)
          ParkEvent.tryParse(Map<String, dynamic>.from(e as Map))
      ].nonNulls.toList();
    } catch (_) {
      return const [];
    }
  }

  /// Open-Meteo(CC BY 4.0) 현재 날씨. 실패하면 null이며 화면에서 자리를 비웁니다.
  Future<Weather?> fetchWeather() async {
    try {
      final response = await _client
          .get(Uri.https('api.open-meteo.com', '/v1/forecast', {
            'latitude': '37.568',
            'longitude': '126.873',
            'current': 'temperature_2m,weather_code,wind_speed_10m',
            'wind_speed_unit': 'ms',
            'timezone': 'Asia/Seoul'
          }))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final now = (jsonDecode(response.body) as Map<String, dynamic>)['current']
          as Map<String, dynamic>;
      return Weather(
          (now['temperature_2m'] as num).toDouble(),
          (now['weather_code'] as num).toInt(),
          (now['wind_speed_10m'] as num).toDouble());
    } catch (_) {
      return null;
    }
  }
}
