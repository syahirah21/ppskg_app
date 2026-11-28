import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/launcher_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/smartmap_look.dart';

/// The combined SmartMap app's front door (25-Nov-2026): PPSKG's own
/// Pengenalan (first time on the phone), Log masuk and Pilih Modul, the same
/// flow as the standalone PPSKG app (main.dart). The combined app does the
/// signing in (HosSmartMap.logMasuk) and says which modules open.
class HadapanSmartMap extends StatefulWidget {
  /// Signed in to the combined app: Pilih Modul, once Log masuk's hand-over
  /// animation has ended.
  final bool masuk;

  const HadapanSmartMap({super.key, required this.masuk});

  @override
  State<HadapanSmartMap> createState() => _HadapanSmartMapState();
}

const _introKey = 'pengenalan_dilihat';

class _HadapanSmartMapState extends State<HadapanSmartMap> {
  /// Whether Pengenalan was seen is read from the phone before anything shows.
  late final Future<void> _sedia = _baca();

  Future<void> _baca() async {
    final prefs = await SharedPreferences.getInstance();
    AppState.introSeen.value = prefs.getBool(_introKey) ?? false;
  }

  @override
  void initState() {
    super.initState();
    // On the front door, not inside a module.
    AppState.app.value = null;
  }

  void _habisPengenalan() {
    AppState.introSeen.value = true;
    SharedPreferences.getInstance().then((p) => p.setBool(_introKey, true));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppState.themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'SmartMap',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        home: FutureBuilder<void>(
          future: _sedia,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Scaffold(backgroundColor: Color(0xFF2B1D10));
            }
            return ValueListenableBuilder<bool>(
              valueListenable: AppState.holdLogin,
              builder: (context, hold, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                child: !widget.masuk || hold
                    ? Theme(
                        key: const ValueKey('signed-out'),
                        data: Sm.front(buildTheme(Brightness.light)),
                        child: ValueListenableBuilder<bool>(
                          valueListenable: AppState.introSeen,
                          builder: (context, seen, _) => AnimatedSwitcher(
                            duration: const Duration(milliseconds: 450),
                            child: seen
                                ? const LoginScreen()
                                : OnboardingScreen(onDone: _habisPengenalan),
                          ),
                        ),
                      )
                    : const LauncherScreen(key: ValueKey('signed-in')),
              ),
            );
          },
        ),
      ),
    );
  }
}
