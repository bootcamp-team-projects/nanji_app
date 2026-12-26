import 'package:flutter/material.dart';

import 'screens/shell.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() => runApp(const ParkingApp());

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
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _state,
        builder: (context, _) => MaterialApp(
          title: '자리난지',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(AppColors.light, Brightness.light),
          darkTheme: buildTheme(AppColors.dark, Brightness.dark),
          themeMode: _state.themeMode,
          home: Shell(state: _state),
        ),
      );
}
