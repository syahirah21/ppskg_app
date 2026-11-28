import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../hos_smartmap.dart' show HosSmartMap;
import '../services/arcgis_service.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'profile_screen.dart';
import '../widgets/smartmap_look.dart';

/// One module in the RISDA SmartMap list.
class _AppInfo {
  final String id;
  final String name;
  final String subtitle;

  /// Deep colour: the module's tab, its button and its drawing.
  final Color deep;

  /// Light colour: the module's card when it is in front.
  final Color tint;

  /// What the module is for, shown on its card.
  final String blurb;

  /// Ready to open; the others show "Akan datang".
  final bool ready;

  const _AppInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.deep,
    required this.tint,
    required this.blurb,
    required this.ready,
  });

  /// Whether it opens now. Inside the combined SmartMap app, the officer's
  /// access in Pengurusan Pengguna decides (checked by the server).
  bool get boleh => HosSmartMap.aktif ? HosSmartMap.boleh(id) : ready;

  /// What a card that does not open says.
  String get tutup => HosSmartMap.aktif ? 'Tiada akses' : 'Akan datang';
}

const _apps = [
  _AppInfo(
    id: 'ppskg',
    name: 'PPSKG',
    subtitle: 'Pekebun kecil getah',
    deep: Sm.teal,
    tint: Color(0xFFDCEDEA),
    blurb:
        'Lot getah pekebun kecil, terkini di peta. Cari lot, lihat status '
        'torehan dan lot berganda.',
    ready: true,
  ),
  _AppInfo(
    id: 'rpg',
    name: 'RPG',
    subtitle: 'Rawatan Penyakit Getah',
    deep: Color(0xFF9E4515),
    tint: Color(0xFFF6E3D6),
    blurb: 'Jejak penyakit getah dan rawatannya mengikut lot.',
    ready: false,
  ),
  _AppInfo(
    id: 'agronomi',
    name: 'Agronomi',
    subtitle: 'Kajian & pengesahan',
    deep: Sm.leaf,
    tint: Color(0xFFE3EEDB),
    blurb: 'Data kajian lapangan, disahkan di lokasi.',
    ready: false,
  ),
];

/// Colours of Pilih Modul (brown and gold, as on Log masuk).
class _L {
  _L._();

  static const dark = Color(0xFF2B1D10);
  static const glow = Color(0xFF4A3218);
  static const ink = Color(0xFF2B1D10);
  static const soft = Color(0xFF5A4A33);
  static const cream = Color(0xFFFCF1D2);
}

/// The wallet: how far each card sits below the one behind it, and a
/// card's height (the front one shows whole).
const _walletStep = 76.0;
const _faceHeight = 220.0;

/// The cards tucked at the bottom while one is out: how much of the first
/// shows, and how far each next one sits below it.
const _tuckPeek = 58.0;
const _tuckStep = 46.0;

/// Smallest height of the card that is out; below this the page scrolls.
const _frontMin = 440.0;

const _move = Duration(milliseconds: 460);

/// Order in the wallet, back to front: PPSKG at the front, whole.
const _walletOrder = [1, 2, 0];

/// "Pilih Modul" (redesigned 22-Nov-2026): what an officer sees after
/// signing in. A dark brown page with the greeting and the modules as cards
/// in a wallet, only their tops showing behind the front one. Tapping a
/// card lifts it out: it rises to the top and opens to show what the module
/// is for and the button to open it, while the others slide down and tuck
/// away at the bottom. Tapping the tucked cards, swiping the open card down
/// or pressing Back puts it back. For now only PPSKG opens; RPG and
/// Agronomi say "Akan datang".
class LauncherScreen extends StatefulWidget {
  const LauncherScreen({super.key});

  @override
  State<LauncherScreen> createState() => _LauncherScreenState();
}

class _LauncherScreenState extends State<LauncherScreen> {
  /// PPSKG's figures: all lots in the layer, and how many are tapped.
  int? _lots;
  int? _bertoreh;

  /// The module lifted out of the wallet (index into [_apps]); null while
  /// all are in the wallet.
  int? _out;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPpskg());
    // A tick added or removed in Pengurusan Pengguna, seen by the combined app.
    HosSmartMap.modulDibenarkan.addListener(_aksesBerubah);
  }

  @override
  void dispose() {
    HosSmartMap.modulDibenarkan.removeListener(_aksesBerubah);
    super.dispose();
  }

  void _aksesBerubah() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPpskg() async {
    try {
      final stats = await ArcGisService().groupBy('STATUS_TOREHAN');
      final total = stats.fold(0, (s, g) => s + g.count);
      final tapped = stats
          .where((g) => g.label == 'Bertoreh')
          .fold(0, (s, g) => s + g.count);
      if (mounted && total > 0) {
        setState(() {
          _lots = total;
          _bertoreh = tapped;
        });
      }
    } catch (_) {
      // The card just says the figures could not be loaded.
      if (mounted) setState(() => _lots = 0);
    }
  }

  void _pick(int? i) {
    if (i == _out) return;
    HapticFeedback.selectionClick();
    setState(() => _out = i);
  }

  void _open(_AppInfo app) {
    if (!app.boleh) return;
    HapticFeedback.selectionClick();
    AppState.ppskgTab = 0;
    if (HosSmartMap.aktif) {
      HosSmartMap.bukaModul?.call(app.id);
    } else {
      AppState.app.value = app.id;
    }
  }

  /// The chips on a module's card.
  List<(String, Color)> _chips(_AppInfo app) {
    if (!app.boleh) return [(app.tutup, app.deep)];
    final lots = _lots;
    if (lots == null) return [('Memuatkan…', app.deep)];
    if (lots == 0) return [('Tidak dapat dimuatkan', app.deep)];
    return [
      ('${fmtInt(lots)} lot', app.deep),
      ('${fmtInt(_bertoreh ?? 0)} bertoreh', Sm.gold),
    ];
  }

  /// Height the tucked cards take at the bottom while one is out.
  static double get _tuckHeight => _tuckPeek + (_apps.length - 2) * _tuckStep;

  /// The cards, [height] tall. In the wallet each sits [_walletStep] below
  /// the one behind it; with one out, it fills the top and the others tuck
  /// in at the bottom. Each card keeps its key, so it slides to its new
  /// place.
  Widget _cards(double height) {
    final out = _out;
    final frontHeight = height - _tuckHeight - 12;
    final children = <Widget>[];
    if (out == null) {
      for (final (k, i) in _walletOrder.indexed) {
        children.add(
          AnimatedPositioned(
            key: ValueKey(_apps[i].id),
            duration: _move,
            curve: Sm.easeInOut,
            top: k * _walletStep,
            left: 0,
            right: 0,
            height: _faceHeight,
            child: _ModuleCard(
              app: _apps[i],
              open: false,
              frontHeight: frontHeight,
              chips: _chips(_apps[i]),
              onTap: () => _pick(i),
              onOpen: () => _open(_apps[i]),
            ),
          ),
        );
      }
      // A quiet hint under the wallet.
      children.add(
        Positioned(
          top: (_apps.length - 1) * _walletStep + _faceHeight + 18,
          left: 0,
          right: 0,
          child: Text(
            'Tekan kad untuk lihat modul',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _L.cream.withValues(alpha: 0.6),
            ),
          ),
        ),
      );
    } else {
      final tucked = [
        for (final i in _walletOrder)
          if (i != out) i,
      ];
      for (final (j, i) in tucked.indexed) {
        final inset = 16.0 - j * 8;
        children.add(
          AnimatedPositioned(
            key: ValueKey(_apps[i].id),
            duration: _move,
            curve: Sm.easeInOut,
            top: height - _tuckHeight + j * _tuckStep,
            left: inset,
            right: inset,
            height: _faceHeight,
            child: _ModuleCard(
              app: _apps[i],
              open: false,
              frontHeight: frontHeight,
              chips: _chips(_apps[i]),
              onTap: () => _pick(null),
              onOpen: () {},
            ),
          ),
        );
      }
      // The card that is out last, so it lies over the rest.
      final app = _apps[out];
      children.add(
        AnimatedPositioned(
          key: ValueKey(app.id),
          duration: _move,
          curve: Sm.easeInOut,
          top: 0,
          left: 0,
          right: 0,
          height: frontHeight,
          child: GestureDetector(
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 300) _pick(null);
            },
            child: _ModuleCard(
              app: app,
              open: true,
              frontHeight: frontHeight,
              chips: _chips(app),
              onTap: () {},
              onOpen: () => _open(app),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: height,
      child: Stack(clipBehavior: Clip.hardEdge, children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final now = DateTime.now();
    final minHeight = _frontMin + _tuckHeight + 12;
    return PopScope(
      // Back puts a card that is out back in the wallet first.
      canPop: _out == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pick(null);
      },
      child: Scaffold(
        backgroundColor: _L.dark,
        endDrawer: const ProfileDrawer(dariPilihModul: true),
        // Nunito for everything on this page (the profile panel keeps its own).
        body: Theme(
          data: Sm.front(Theme.of(context)),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.4, -0.8),
                  radius: 1.3,
                  colors: [_L.glow, _L.dark],
                ),
              ),
              child: _Narrow(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 0),
                      child: _TopRow(salam: '${smSalam(now)},'),
                    ),
                    SmRise(
                      delay: const Duration(milliseconds: 60),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'RISDA SMARTMAP',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.7,
                                color: Sm.gold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Pilih Modul',
                              style: Sm.round(size: 32, color: _L.cream),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // No connection: the list is the one from the last sign-in.
                    ValueListenableBuilder<bool>(
                      valueListenable: HosSmartMap.luarTalian,
                      builder: (context, luar, _) => AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Sm.easeInOut,
                        child: luar
                            ? const Padding(
                                padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                                child: _NotisLuarTalian(),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ),
                    Expanded(
                      child: SmRise(
                        delay: const Duration(milliseconds: 140),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
                          child: LayoutBuilder(
                            builder: (context, c) => c.maxHeight >= minHeight
                                ? _cards(c.maxHeight)
                                : SingleChildScrollView(
                                    child: _cards(minHeight),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown while there is no connection: the modules are the ones saved at
/// the last sign-in, and a tick changed since then shows once back online.
class _NotisLuarTalian extends StatelessWidget {
  const _NotisLuarTalian();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
    decoration: BoxDecoration(
      color: _L.cream.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Sm.gold.withValues(alpha: 0.35)),
    ),
    child: Row(
      children: [
        const Icon(Icons.cloud_off_rounded, size: 18, color: Sm.gold),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Tiada sambungan. Modul di bawah mengikut log masuk terakhir anda.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: _L.cream.withValues(alpha: 0.85),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Keeps the content phone-width on a wide screen.
class _Narrow extends StatelessWidget {
  final Widget child;

  const _Narrow({required this.child});

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: child,
    ),
  );
}

/// Avatar, greeting and name; tapping the avatar opens the profile panel
/// (where Log keluar is).
class _TopRow extends StatelessWidget {
  final String salam;

  const _TopRow({required this.salam});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthUser?>(
      valueListenable: HosSmartMap.penggunaPaparan,
      builder: (context, user, _) => Row(
        children: [
          Material(
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Sm.goldSoft, Sm.gold],
                ),
              ),
              child: InkWell(
                onTap: () => Scaffold.of(context).openEndDrawer(),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: Text(
                      user?.initials ?? '?',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _L.dark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  salam,
                  style: TextStyle(
                    fontSize: 12,
                    color: _L.cream.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  user?.displayName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: _L.cream,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Profil',
            child: Material(
              color: _L.cream.withValues(alpha: 0.1),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Scaffold.of(context).openEndDrawer(),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: _L.cream,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One module's card: its coloured face while it is in the wallet or tucked
/// away, or the full card in its light colour while it is out. The full
/// card is laid out at [frontHeight] and clipped, so it does not squash
/// while it slides; the face likewise at [_faceHeight].
class _ModuleCard extends StatelessWidget {
  final _AppInfo app;
  final bool open;
  final double frontHeight;
  final List<(String, Color)> chips;
  final VoidCallback onTap;
  final VoidCallback onOpen;

  const _ModuleCard({
    required this.app,
    required this.open,
    required this.frontHeight,
    required this.chips,
    required this.onTap,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(open ? 28 : 24);
    return AnimatedContainer(
      duration: _move,
      curve: Sm.easeInOut,
      decoration: BoxDecoration(
        color: open ? app.tint : app.deep,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: open ? 0.3 : 0.2),
            blurRadius: open ? 30 : 16,
            offset: Offset(0, open ? 12 : -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Sm.ease,
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?current]),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.02),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: open
              ? OverflowBox(
                  key: const ValueKey('open'),
                  alignment: Alignment.topCenter,
                  minHeight: frontHeight,
                  maxHeight: frontHeight,
                  child: _FrontBody(app: app, chips: chips, onOpen: onOpen),
                )
              : OverflowBox(
                  key: const ValueKey('face'),
                  alignment: Alignment.topCenter,
                  minHeight: _faceHeight,
                  maxHeight: _faceHeight,
                  child: _Face(app: app, chips: chips, onTap: onTap),
                ),
        ),
      ),
    );
  }
}

/// A module's card face in the wallet: its name and tag along the top
/// (all that shows of the cards behind), and on the front card its status,
/// its chips and a faint drawing.
class _Face extends StatelessWidget {
  final _AppInfo app;
  final List<(String, Color)> chips;
  final VoidCallback onTap;

  const _Face({required this.app, required this.chips, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${app.name}, ${app.subtitle}${app.boleh ? '' : ', ${app.tutup.toLowerCase()}'}',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              // Faint drawing in the corner.
              Positioned(
                right: -6,
                bottom: -4,
                width: 170,
                height: 138,
                child: Opacity(
                  opacity: 0.22,
                  child: CustomPaint(painter: _Art(app.id, tone: Colors.white)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 60,
                      child: Row(
                        children: [
                          Text(
                            app.name.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              app.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                          Icon(
                            app.boleh
                                ? Icons.north_east_rounded
                                : Icons.lock_outline_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, color) in chips)
                          Container(
                            padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color == app.deep
                                        ? Colors.white
                                        : color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The module in front: name, tag, chips, drawing, what it is for and the
/// button to open it.
class _FrontBody extends StatelessWidget {
  final _AppInfo app;
  final List<(String, Color)> chips;
  final VoidCallback onOpen;

  const _FrontBody({
    required this.app,
    required this.chips,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final ready = app.boleh;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 34,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: _L.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.subtitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _L.soft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: ready ? 'Buka ${app.name}' : app.tutup,
                child: Material(
                  color: ready ? _L.dark : _L.dark.withValues(alpha: 0.1),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: ready ? onOpen : null,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        ready
                            ? Icons.north_east_rounded
                            : Icons.lock_outline_rounded,
                        size: 20,
                        color: ready ? _L.cream : _L.soft,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, color) in chips)
                Container(
                  padding: const EdgeInsets.fromLTRB(9, 6, 12, 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _L.ink,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 260 / 210,
                  child: CustomPaint(painter: _Art(app.id)),
                ),
              ),
            ),
          ),
          Text(
            // Inside the combined app a locked module says whom to ask.
            ready || !HosSmartMap.aktif
                ? app.blurb
                : 'Anda belum diberi akses kepada modul ini. Hubungi '
                      'pentadbir sistem di pejabat anda untuk mendapatkannya.',
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: _L.soft,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: ready ? onOpen : null,
              style: FilledButton.styleFrom(
                backgroundColor: app.deep,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _L.dark.withValues(alpha: 0.1),
                disabledForegroundColor: _L.soft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: Text(ready ? 'Buka ${app.name}' : app.tutup),
            ),
          ),
        ],
      ),
    );
  }
}

/// A calm line drawing for each module: lots on a map with a pin (PPSKG),
/// a rubber leaf with a treatment mark (RPG), a study plot with a checklist
/// (Agronomi). Drawn on a 260×210 grid, scaled to fit. With [tone] the
/// whole drawing is in that one colour (on the coloured card faces).
class _Art extends CustomPainter {
  final String id;
  final Color? tone;

  _Art(this.id, {this.tone});

  static const _paper = Color(0xFFFCF1D2);

  Paint _line(Color c, double w, [double a = 1]) => Paint()
    ..color = (tone ?? c).withValues(alpha: a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // In one colour, fills stay light so the lines read over them.
  Paint _fill(Color c, [double a = 1]) => Paint()
    ..color = tone == null
        ? c.withValues(alpha: a)
        : tone!.withValues(alpha: math.min(a, 0.3));

  Path _poly(List<Offset> p) => Path()..addPolygon(p, true);

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 260, size.height / 210);
    canvas
      ..translate((size.width - 260 * s) / 2, (size.height - 210 * s) / 2)
      ..scale(s);
    switch (id) {
      case 'ppskg':
        _ppskg(canvas);
      case 'rpg':
        _rpg(canvas);
      default:
        _agronomi(canvas);
    }
  }

  void _ppskg(Canvas c) {
    const teal = Sm.teal;
    const deep = Sm.tealDeep;
    c.drawPath(
      Path()
        ..moveTo(30, 150)
        ..lineTo(95, 118)
        ..lineTo(170, 140)
        ..lineTo(232, 104),
      _line(teal, 1.5, 0.25),
    );
    final a = _poly(const [
      Offset(40, 60),
      Offset(110, 34),
      Offset(178, 52),
      Offset(150, 112),
      Offset(70, 120),
    ]);
    c
      ..drawPath(a, _fill(teal, 0.12))
      ..drawPath(a, _line(teal, 2));
    final b = _poly(const [
      Offset(178, 52),
      Offset(232, 70),
      Offset(222, 128),
      Offset(150, 112),
    ]);
    c
      ..drawPath(b, _fill(teal, 0.28))
      ..drawPath(b, _line(teal, 2));
    _dashed(
      c,
      _poly(const [
        Offset(70, 120),
        Offset(150, 112),
        Offset(160, 176),
        Offset(58, 182),
      ]),
      _line(teal, 2),
    );
    c.drawLine(
      const Offset(110, 34),
      const Offset(150, 112),
      _line(teal, 1.2, 0.5),
    );
    final tree = _line(deep, 1.6);
    for (final p in const [
      Offset(78, 78),
      Offset(104, 88),
      Offset(130, 70),
      Offset(196, 94),
    ]) {
      final x = p.dx, y = p.dy;
      c.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x, y - 10)
          ..cubicTo(x - 5, y - 16, x - 5, y - 22, x, y - 26)
          ..cubicTo(x + 5, y - 22, x + 5, y - 16, x, y - 10),
        tree,
      );
    }
    final pin = Path()
      ..moveTo(186, 32)
      ..cubicTo(176, 32, 169, 39, 169, 48)
      ..cubicTo(169, 60, 186, 76, 186, 76)
      ..cubicTo(186, 76, 203, 60, 203, 48)
      ..cubicTo(203, 39, 196, 32, 186, 32)
      ..close();
    c
      ..drawPath(pin, _fill(_paper))
      ..drawPath(pin, _line(deep, 2))
      ..drawCircle(const Offset(186, 48), 5, _fill(Sm.gold))
      ..drawCircle(const Offset(186, 48), 5, _line(deep, 1.6));
  }

  void _rpg(Canvas c) {
    const base = Sm.rpg;
    const dark = Color(0xFF8A3C12);
    c.translate(10, 0); // drawn on a 240-wide grid
    c.drawLine(const Offset(120, 186), const Offset(120, 104), _line(dark, 2));
    final left = Path()
      ..moveTo(120, 104)
      ..cubicTo(88, 100, 66, 74, 70, 36)
      ..cubicTo(104, 38, 124, 64, 120, 104)
      ..close();
    final right = Path()
      ..moveTo(120, 104)
      ..cubicTo(152, 100, 174, 74, 170, 36)
      ..cubicTo(136, 38, 116, 64, 120, 104)
      ..close();
    for (final leaf in [left, right]) {
      c
        ..drawPath(leaf, _fill(base, 0.14))
        ..drawPath(leaf, _line(dark, 2));
    }
    c.drawPath(
      Path()
        ..moveTo(120, 104)
        ..cubicTo(116, 74, 122, 44, 120, 20),
      _line(dark, 1.4, 0.6),
    );
    final spot = _fill(base, 0.5);
    c
      ..drawCircle(const Offset(92, 62), 5, spot)
      ..drawCircle(const Offset(104, 80), 3.5, spot)
      ..drawCircle(const Offset(150, 58), 4, spot)
      ..drawCircle(const Offset(176, 140), 26, _fill(_paper))
      ..drawCircle(const Offset(176, 140), 26, _line(dark, 2))
      ..drawLine(
        const Offset(176, 128),
        const Offset(176, 152),
        _line(dark, 2.4),
      )
      ..drawLine(
        const Offset(164, 140),
        const Offset(188, 140),
        _line(dark, 2.4),
      )
      ..drawLine(
        const Offset(40, 186),
        const Offset(200, 186),
        _line(dark, 1.5, 0.25),
      );
  }

  void _agronomi(Canvas c) {
    const base = Sm.leaf;
    const dark = Color(0xFF2E5A22);
    c.translate(5, 0); // drawn on a 250-wide grid
    final shade = _fill(base, 0.22);
    c
      ..drawRect(const Rect.fromLTWH(70, 70, 40, 40), shade)
      ..drawRect(const Rect.fromLTWH(110, 110, 40, 40), shade);
    final grid = _line(dark, 1.6, 0.5);
    for (final y in const [70.0, 110.0, 150.0]) {
      c.drawLine(Offset(30, y), Offset(150, y), grid);
    }
    for (final x in const [70.0, 110.0]) {
      c.drawLine(Offset(x, 40), Offset(x, 180), grid);
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 40, 120, 140),
        const Radius.circular(6),
      ),
      _line(dark, 2),
    );
    final card = RRect.fromRectAndRadius(
      const Rect.fromLTWH(150, 62, 74, 96),
      const Radius.circular(8),
    );
    final ink = _line(dark, 2);
    c
      ..drawRRect(card, _fill(_paper))
      ..drawRRect(card, ink);
    for (final y in const [84.0, 108.0]) {
      c
        ..drawPath(
          Path()
            ..moveTo(162, y)
            ..lineTo(167, y + 5)
            ..lineTo(176, y - 5),
          ink,
        )
        ..drawLine(Offset(184, y), Offset(212, y), ink);
    }
    c.drawLine(const Offset(162, 132), const Offset(212, 132), ink);
  }

  @override
  bool shouldRepaint(_Art old) => old.id != id || old.tone != tone;
}
