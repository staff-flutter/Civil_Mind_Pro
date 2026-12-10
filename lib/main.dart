import 'package:civil_mind_pro/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'app_state.dart';
import 'boq/boq_state.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'package:flutter/services.dart';

const bool kSkipLogin = true;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    // DeviceOrientation.portraitDown, // uncomment to allow upside-down portrait too
  ]);
  runApp(const CivilMindApp());
}

class CivilMindApp extends StatefulWidget {
  const CivilMindApp({super.key});

  @override
  State<CivilMindApp> createState() => _CivilMindAppState();
}

class _CivilMindAppState extends State<CivilMindApp> {
  final AppState appState = AppState();
  final boqState = BoqState();

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    // appState.boot();
    // boqState.boot();
    _initializeApps();

  }

  void _onStateChanged() => setState(() {});

  @override
  void dispose() {
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CivilMind Pro',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: !appState.booted
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : (appState.isLoggedIn
          ? HomeShell(appState: appState, boqState: boqState)
          : AuthScreen(appState: appState)),
    );
  }

  Future _initializeApps() async {
    try {
      await appState.boot();
    } catch (e) {
      debugPrint('AppState boot failed: $e');
      // Force state to unblock the UI if needed
    }

    try {
      await boqState.boot();
    } catch (e) {
      debugPrint('BoqState boot failed: $e');
    }
  }
}
