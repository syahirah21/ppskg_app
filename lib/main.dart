import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hos_smartmap.dart';
import 'screens/home_shell.dart';
import 'screens/launcher_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_service.dart';
import 'services/draft_service.dart';
import 'services/embed.dart';
import 'services/embed_bridge.dart';
import 'services/smartmap_api.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/smartmap_look.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kEmbedded) {
    // Light or dark follows SmartMap, from the start and whenever it changes.
    if (Uri.base.queryParameters['tema'] == 'dark') {
      AppState.themeMode.value = ThemeMode.dark;
    }
    listenForTheme(
      (dark) =>
          AppState.themeMode.value = dark ? ThemeMode.dark : ThemeMode.light,
    );
  } else {
    // Brings back drafts and queued edits saved on this device. Inside
    // SmartMap this waits until it's known whose they are (_SmartMapGate).
    await DraftService.init();
    await AuthService.restoreSession();
    // Pengenalan shows the first time the app is opened on this phone.
    final prefs = await SharedPreferences.getInstance();
    AppState.introSeen.value = prefs.getBool(_introKey) ?? false;
  }
  // Send anything queued as soon as the officer comes back to the app.
  AppLifecycleListener(
    onResume: () {
      if (!kEmbedded) AuthService.refresh();
      if (DraftService.queuedCount > 0) DraftService.sync();
    },
  );
  runApp(const PpskgApp());
}

const _introKey = 'pengenalan_dilihat';

/// Leaves Pengenalan for Log masuk, and remembers it on this phone.
void _finishIntro() {
  AppState.introSeen.value = true;
  SharedPreferences.getInstance().then((p) => p.setBool(_introKey, true));
}

class PpskgApp extends StatelessWidget {
  const PpskgApp({super.key});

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
        // Text reads large on laptop screens, so shrink it a little there.
        builder: (context, child) => isDesktop(context)
            ? MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(desktopTextScale),
                ),
                child: child!,
              )
            : child!,
        home: kEmbedded
            ? const _SmartMapGate()
            // Inside the combined SmartMap app, Pengenalan, Log masuk and
            // Pilih Modul are its front door (hadapan_smartmap.dart): PPSKG
            // opens straight on its tabs, and a signed-out PPSKG goes back
            // to that app's Log masuk.
            : HosSmartMap.aktif
            ? ValueListenableBuilder<AuthUser?>(
                valueListenable: AuthService.user,
                builder: (context, user, _) =>
                    user == null ? const _KeHos() : const HomeShell(),
              )
            : ValueListenableBuilder<AuthUser?>(
                valueListenable: AuthService.user,
                // The login page is always light; dark mode is chosen inside.
                // Log masuk stays up while it plays its hand-over animation.
                builder: (context, user, _) => ValueListenableBuilder<bool>(
                  valueListenable: AppState.holdLogin,
                  builder: (context, hold, _) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    child: user == null || hold
                        ? Theme(
                            key: const ValueKey('signed-out'),
                            data: Sm.front(buildTheme(Brightness.light)),
                            // Pengenalan first (first time only), then Log masuk.
                            child: ValueListenableBuilder<bool>(
                              valueListenable: AppState.introSeen,
                              builder: (context, seen, _) => AnimatedSwitcher(
                                duration: const Duration(milliseconds: 450),
                                child: seen
                                    ? const LoginScreen()
                                    : OnboardingScreen(onDone: _finishIntro),
                              ),
                            ),
                          )
                        // After signing in: the app list, then the chosen app.
                        : ValueListenableBuilder<String?>(
                            key: const ValueKey('signed-in'),
                            valueListenable: AppState.app,
                            builder: (context, app, _) => app == 'ppskg'
                                ? const HomeShell()
                                : const LauncherScreen(),
                          ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Combined SmartMap app only: PPSKG is signed out (Log keluar, or SmartMap
/// refused the token), so hand back to that app's own login, once.
class _KeHos extends StatefulWidget {
  const _KeHos();

  @override
  State<_KeHos> createState() => _KeHosState();
}

class _KeHosState extends State<_KeHos> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => HosSmartMap.keluar?.call());
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Inside SmartMap: picks up the signed-in officer from the SmartMap session
/// instead of showing the login screen.
class _SmartMapGate extends StatefulWidget {
  const _SmartMapGate();

  @override
  State<_SmartMapGate> createState() => _SmartMapGateState();
}

class _SmartMapGateState extends State<_SmartMapGate> {
  late Future<void> _ready = _load();

  Future<void> _load() async {
    await AuthService.loadFromSmartMap();
    await DraftService.init(owner: AuthService.user.value!.username);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final error = snapshot.error;
        if (error == null) return const HomeShell();
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DraftService.describeError(error),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: error is SessionEndedException
                        ? reloadSmartMapPage
                        : () => setState(() {
                            _ready = _load();
                          }),
                    child: Text(
                      error is SessionEndedException
                          ? 'Muat semula'
                          : 'Cuba lagi',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
