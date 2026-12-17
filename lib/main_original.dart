import 'package:flutter/material.dart';

import 'models/app_models.dart';
import 'pages/app_shell.dart';
import 'pages/auth_page.dart';
import 'services/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = await LocalStore.readSession();
  final darkMode = await LocalStore.readDarkMode();
  runApp(
    AgriSenseApp(
      session: session,
      darkMode: darkMode,
    ),
  );
}

class AgriSenseApp extends StatefulWidget {
  final Map<String, dynamic>? session;
  final bool darkMode;

  const AgriSenseApp({
    super.key,
    required this.session,
    required this.darkMode,
  });

  @override
  State<AgriSenseApp> createState() => _AgriSenseAppState();
}

class _AgriSenseAppState extends State<AgriSenseApp> {
  AppUser? _user;
  String? _token;
  late bool _darkMode;

  @override
  void initState() {
    super.initState();
    _darkMode = widget.darkMode;
    _user = widget.session?['user'] as AppUser?;
    _token = widget.session?['token']?.toString();
  }

  Future<void> _signedIn(String token, AppUser user) async {
    await LocalStore.saveSession(token, user);
    if (!mounted) return;
    setState(() {
      _token = token;
      _user = user;
    });
  }

  Future<void> _signedOut() async {
    await LocalStore.clearSession();
    if (!mounted) return;
    setState(() {
      _token = null;
      _user = null;
    });
  }

  Future<void> _changeTheme(bool value) async {
    await LocalStore.saveDarkMode(value);
    if (!mounted) return;
    setState(() => _darkMode = value);
  }

  ThemeData _makeTheme(bool dark) {
    final scheme = ColorScheme.fromSeed(
      seedColor: dark ? const Color(0xff9BCB80) : const Color(0xff27664D),
      brightness: dark ? Brightness.dark : Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xff111A17) : const Color(0xffF3F6F0),
      appBarTheme: AppBarTheme(
        backgroundColor:
            dark ? const Color(0xff111A17) : const Color(0xffF3F6F0),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xff1B2822) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: dark ? Colors.white12 : const Color(0xffE3E9E0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgriSense',
      debugShowCheckedModeBanner: false,
      theme: _makeTheme(false),
      darkTheme: _makeTheme(true),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: _user == null
          ? AuthPage(onSignedIn: _signedIn)
          : AppShell(
              user: _user!,
              token: _token ?? '',
              darkMode: _darkMode,
              onThemeChanged: _changeTheme,
              onSignedOut: _signedOut,
            ),
    );
  }
}
