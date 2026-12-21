import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api/api_client.dart';
import 'auth/auth_service.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';

class SaversStopApp extends StatefulWidget {
  const SaversStopApp({super.key});

  @override
  State<SaversStopApp> createState() => _SaversStopAppState();
}

class _SaversStopAppState extends State<SaversStopApp> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late final ApiClient _api;
  late final AuthService _auth;

  bool _checkingSession = true;
  bool _authenticated = false;
  String? _startupError;
  ThemeMode _themeMode = ThemeMode.system;
  String? _themePreferenceError;

  @override
  void initState() {
    super.initState();
    _api = ApiClient();
    _auth = AuthService(api: _api, storage: _storage);
    _api.onUnauthorized = _handleUnauthorized;
    unawaited(_restoreSession());
    unawaited(_restoreThemeMode());
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    try {
      final authenticated = await _auth.restoreSession();
      if (!mounted) return;
      setState(() {
        _authenticated = authenticated;
        _checkingSession = false;
        _startupError = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _checkingSession = false;
        _startupError = error.toString();
      });
    }
  }

  Future<void> _signIn(String username, String password) async {
    await _auth.signIn(username: username, password: password);
    if (!mounted) return;
    setState(() {
      _authenticated = true;
      _startupError = null;
    });
  }

  Future<void> _signOut() async {
    await _auth.signOut();
    if (!mounted) return;
    setState(() {
      _authenticated = false;
      _startupError = null;
    });
  }

  Future<void> _handleUnauthorized() async {
    await _signOut();
  }

  Future<void> _restoreThemeMode() async {
    try {
      final savedMode = await _storage.read(key: 'saversstop_theme_mode');
      final themeMode =
          ThemeMode.values.where((mode) => mode.name == savedMode).firstOrNull;
      if (!mounted) return;
      setState(() {
        _themeMode = themeMode ?? ThemeMode.system;
        _themePreferenceError = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _themePreferenceError =
            'Could not load the saved theme preference: $error';
      });
    }
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    await _storage.write(
      key: 'saversstop_theme_mode',
      value: themeMode.name,
    );
    if (!mounted) return;
    setState(() {
      _themeMode = themeMode;
      _themePreferenceError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SaversStop',
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: _checkingSession
          ? const _SessionLoadingScreen()
          : _startupError != null
              ? _SessionErrorScreen(
                  message: _startupError!,
                  onRetry: () {
                    setState(() {
                      _checkingSession = true;
                      _startupError = null;
                    });
                    unawaited(_restoreSession());
                  },
                )
              : _authenticated
                  ? AppShell(
                      api: _api,
                      onSignOut: _signOut,
                      themeMode: _themeMode,
                      themePreferenceError: _themePreferenceError,
                      onThemeModeChanged: _setThemeMode,
                    )
                  : LoginScreen(onSignIn: _signIn),
    );
  }
}

class _SessionLoadingScreen extends StatelessWidget {
  const _SessionLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _SessionErrorScreen extends StatelessWidget {
  const _SessionErrorScreen({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 40),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
