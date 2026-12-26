import 'package:flutter/material.dart';

import 'screens/shell.dart';
import 'state/app_state.dart';

void main() => runApp(const ParkingApp());

const ink = Color(0xff142c36);
const muted = Color(0xff566670);
const line = Color(0xffdbe4ea);
const brand = Color(0xff1f6fb2);

class ParkingApp extends StatefulWidget {
  const ParkingApp({super.key, this.state});

  final AppState? state;

  @override
  State<ParkingApp> createState() => _ParkingAppState();
}

class _ParkingAppState extends State<ParkingApp> {
  late final AppState _state = widget.state ?? AppState();

  @override
  void initState() {
    super.initState();
    _state.start();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '자리난지',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Pretendard',
        colorScheme: ColorScheme.fromSeed(
            seedColor: brand, primary: brand, surface: Colors.white),
        scaffoldBackgroundColor: const Color(0xfff4f8fb),
        appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xfff4f8fb),
            foregroundColor: ink,
            scrolledUnderElevation: 0,
            centerTitle: false),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: ink,
              letterSpacing: -.6,
              height: 1.3),
          titleLarge: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: ink,
              letterSpacing: -.3),
          titleMedium:
              TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: ink),
          bodyMedium: TextStyle(fontSize: 15, color: ink, height: 1.5),
          bodySmall: TextStyle(fontSize: 13, color: muted, height: 1.5),
        ),
      ),
      home: ListenableBuilder(
          listenable: _state, builder: (context, _) => Shell(state: _state)),
    );
  }
}
