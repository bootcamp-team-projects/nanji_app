import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/forecast.dart';
import '../models/guide.dart';
import '../models/lot.dart';
import '../models/trip_plan.dart';
import '../services/parking_api.dart';

class ParkingAlert {
  const ParkingAlert(this.time, this.message);
  final DateTime time;
  final String message;
}

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState({
    ParkingApi? api,
    DateTime Function()? clock,
    Future<NanjiModel?> Function()? loadModel,
    Future<Guide> Function()? loadGuide,
  })  : _api = api ?? ParkingApi(),
        _loadModel = loadModel ?? NanjiModel.load,
        _loadGuide = loadGuide ?? Guide.load,
        _clock = clock ?? _koreaNow;

  static const refreshEvery = Duration(minutes: 5);
  static const forecastRegion = '난지';

  static DateTime _koreaNow() {
    final t = DateTime.now().toUtc().add(const Duration(hours: 9));
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  final ParkingApi _api;
  final Future<NanjiModel?> Function() _loadModel;
  final Future<Guide> Function() _loadGuide;
  final DateTime Function() _clock;
  Timer? _timer;
  NanjiModel? _model;
  bool _disposed = false;

  Guide guide = Guide.empty;
  List<ParkEvent> _remoteEvents = const [];
  Weather? weather;
  ThemeMode themeMode = ThemeMode.light;
  List<Lot> lots = const [];
  Set<String> favorites = {};
  Set<String> watched = {};
  List<ParkingAlert> alerts = const [];
  String homeId = 'portal-난지';
  int travelMinutes = 30;
  DateTime? fetchedAt;
  bool loading = false;
  bool failed = false;
  bool sample = false;

  DateTime get now => _clock();
  Lot? get home => _byId(homeId) ?? (lots.isEmpty ? null : lots.first);
  bool get hasForecast => home?.region == forecastRegion;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    final prefs = await SharedPreferences.getInstance();
    favorites = (prefs.getStringList('nanji.saved.v1') ?? const []).toSet();
    watched = (prefs.getStringList('nanji.watched.v1') ?? const []).toSet();
    homeId = prefs.getString('nanji.home.v1') ?? homeId;
    travelMinutes = prefs.getInt('nanji.travel.v1') ?? travelMinutes;
    themeMode =
        ThemeMode.values.asNameMap()[prefs.getString('nanji.theme.v1')] ??
            themeMode;
    _model = await _loadModel();
    guide = await _loadGuide();
    notifyListeners();
    unawaited(_loadExtras());
    await refresh();
    _timer = Timer.periodic(refreshEvery, (_) => refresh());
  }

  Future<void> _loadExtras() async {
    final (events, current) =
        await (_api.fetchEvents(), _api.fetchWeather()).wait;
    if (_disposed) return;
    _remoteEvents = events;
    weather = current;
    notifyListeners();
  }

  List<ParkEvent> get events => mergeEvents(guide.events, _remoteEvents, now);
  List<ParkEvent> eventsAt(String region) =>
      events.where((e) => e.regions.contains(region)).toList();
  ParkGuide? guideOf(Lot lot) => guide.parks[lot.region];

  Lot? lotIn(String region) {
    for (final lot in lots) {
      if (lot.region == region) return lot;
    }
    return null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    notifyListeners();
    try {
      final next = await _api.fetch();
      if (!sample) _collectAlerts(next);
      lots = next;
      fetchedAt = now;
      failed = false;
      sample = false;
    } catch (_) {
      failed = true; // 이전 자료가 있으면 그대로 두고 화면에서 알림
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void showSample() {
    lots = sampleLots;
    sample = true;
    fetchedAt = null;
    notifyListeners();
  }

  void _collectAlerts(List<Lot> next) {
    final found = <ParkingAlert>[];
    for (final lot in next.where((l) => watched.contains(l.id))) {
      final before = _byId(lot.id)?.free;
      final after = lot.free;
      final line = (lot.capacity ?? 0) * .05;
      if (before != null && after != null && before <= line && after > line) {
        found.add(ParkingAlert(now, '${lot.name}에 빈자리가 생겼습니다. 현재 $after면'));
      }
    }
    if (found.isNotEmpty) alerts = [...found, ...alerts].take(20).toList();
  }

  Lot? _byId(String id) {
    for (final lot in lots) {
      if (lot.id == id) return lot;
    }
    return null;
  }

  List<ForecastPoint> get forecast {
    final lot = home;
    if (!hasForecast || lot?.free == null || _model == null) return const [];
    return _model!.forecast(now, lot!.capacity!, lot.occupied!);
  }

  TripPlan get plan => TripPlan.build(
        forecast: forecast,
        now: now,
        travelMinutes: travelMinutes,
      );

  Future<void> _save(Future<void> Function(SharedPreferences p) write) async {
    notifyListeners();
    await write(await SharedPreferences.getInstance());
  }

  Future<void> toggleFavorite(String id) {
    favorites = favorites.contains(id)
        ? ({...favorites}..remove(id))
        : {...favorites, id};
    return _save((p) => p.setStringList('nanji.saved.v1', favorites.toList()));
  }

  Future<void> toggleWatch(String id) {
    watched =
        watched.contains(id) ? ({...watched}..remove(id)) : {...watched, id};
    return _save((p) => p.setStringList('nanji.watched.v1', watched.toList()));
  }

  Future<void> setHome(String id) {
    homeId = id;
    return _save((p) => p.setString('nanji.home.v1', id));
  }

  Future<void> setTheme(ThemeMode mode) {
    themeMode = mode;
    return _save((p) => p.setString('nanji.theme.v1', mode.name));
  }

  Future<void> setTravelMinutes(int value) {
    travelMinutes = value;
    return _save((p) => p.setInt('nanji.travel.v1', value));
  }
}
