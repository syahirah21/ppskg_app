import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../hos_smartmap.dart' show aset, kNunito, HosSmartMap;
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/login_dot_map.dart';
import '../widgets/login_welcome.dart';
import '../widgets/smartmap_look.dart';

/// Log masuk. On a phone (redesigned 15-Nov-2026): a gold scene with the
/// three map layers turning slowly, and the sign-in sheet rising from the
/// bottom; after signing in the sheet slides away and the layers lift apart
/// before the app list opens. On a laptop the brand panel sits on the left.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  final _formKey = GlobalKey();

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  bool _obscure = true;
  bool _loading = false;

  /// Ingat saya: keep the No. Pekerja on this phone (never the password).
  bool _remember = true;

  /// Signed in; the welcome screen is showing.
  bool _boot = false;

  /// Completes when the officer taps Teruskan on the welcome screen.
  Completer<void>? _welcomeDone;

  static const _rememberKey = 'login_ingat_saya';
  static const _idKey = 'login_no_pekerja';

  /// The server refused these details: the password box is outlined in red
  /// until the officer types again.
  bool _bad = false;
  String? _error = _notis();

  /// Why the officer was signed out: the combined app's reason, or PPSKG's.
  static String? _notis() {
    final n = HosSmartMap.notis;
    HosSmartMap.notis = null;
    return n ?? AuthService.takeNotice();
  }

  bool get _filled =>
      _username.text.trim().isNotEmpty && _password.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _username.addListener(_onInput);
    _password.addListener(_onInput);
    unawaited(_loadRemember());
  }

  Future<void> _loadRemember() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_rememberKey) ?? true;
    final id = prefs.getString(_idKey);
    if (!mounted) return;
    setState(() => _remember = remember);
    if (remember && id != null && _username.text.isEmpty) _username.text = id;
  }

  void _setRemember(bool v) {
    HapticFeedback.selectionClick();
    setState(() => _remember = v);
  }

  Future<void> _saveRemember() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, _remember);
    if (_remember) {
      await prefs.setString(_idKey, _username.text.trim());
    } else {
      await prefs.remove(_idKey);
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _onInput() => setState(() {
    if (_bad) {
      _bad = false;
      _error = null;
    }
  });

  Future<void> _submit() async {
    if (!_filled || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final desktop = isDesktop(context);
    // Keep this screen up after signing in until the hand-over animation ends.
    AppState.holdLogin.value = true;
    try {
      // Inside the combined app this signs in to every module at once.
      await (HosSmartMap.logMasuk ?? AuthService.login)(
        _username.text,
        _password.text,
      );
      await _saveRemember();
      if (!desktop && mounted) {
        // The welcome screen: it stays a few seconds, or until Teruskan.
        final done = _welcomeDone = Completer<void>();
        setState(() => _boot = true);
        await Future.any([
          done.future,
          Future<void>.delayed(const Duration(milliseconds: 3600)),
        ]);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _bad = true;
        });
        HapticFeedback.mediumImpact();
        _shake.forward(from: 0);
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal log masuk: $e');
    } finally {
      AppState.holdLogin.value = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  void _forgot() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Sm.forest,
          content: Text(
            'Sila hubungi pentadbir SmartMap di pejabat anda untuk set '
            'semula kata laluan.',
          ),
        ),
      );
  }

  /// The white card with the two boxes and the button.
  Widget _card() => AnimatedBuilder(
    animation: _shake,
    builder: (context, child) => Transform.translate(
      offset: Offset(
        math.sin(_shake.value * 4 * math.pi) * 6 * (1 - _shake.value),
        0,
      ),
      child: child,
    ),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x210E1C12),
            blurRadius: 34,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'No. Pekerja / No. KP',
              icon: Icons.badge_outlined,
              child: TextField(
                controller: _username,
                enabled: !_loading,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _passwordFocus.requestFocus(),
                style: _inputStyle,
                decoration: _bare,
              ),
            ),
            const SizedBox(height: 10),
            _Field(
              label: 'Kata laluan',
              icon: Icons.lock_outline_rounded,
              bad: _bad,
              trailing: IconButton(
                tooltip: _obscure
                    ? 'Tunjuk kata laluan'
                    : 'Sembunyi kata laluan',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: Sm.muted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
              child: TextField(
                controller: _password,
                focusNode: _passwordFocus,
                enabled: !_loading,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style: _inputStyle,
                decoration: _bare,
              ),
            ),
            const SizedBox(height: 10),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline, size: 17, color: Sm.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Sm.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Faded until both boxes are filled.
            AnimatedOpacity(
              opacity: _filled || _loading ? 1 : 0.42,
              duration: const Duration(milliseconds: 250),
              child: SmButton(
                label: 'Log masuk',
                loading: _loading,
                onPressed: _filled ? _submit : null,
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: TextButton(
                onPressed: _forgot,
                style: TextButton.styleFrom(
                  foregroundColor: Sm.goldDeep,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Lupa kata laluan?'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final greeting = smSalam(DateTime.now());
    if (isDesktop(context)) {
      return Scaffold(
        backgroundColor: Sm.cream,
        body: Row(
          children: [
            const Expanded(flex: 5, child: _BrandPanel()),
            Expanded(
              flex: 4,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          greeting,
                          textAlign: TextAlign.center,
                          style: Sm.serif(size: 25),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Log masuk untuk teruskan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: Sm.muted),
                        ),
                        const SizedBox(height: 20),
                        _card(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    // Phone (22-Nov-2026): the logo on a live contour map on top, soft
    // yellow bottom with the form. Scrolls when the keyboard is up. After
    // signing in, the welcome screen comes up over it.
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    final plot = math.min(260.0, width * 0.62);
    return Stack(
      children: [
        _phone(top, bottom, plot),
        if (_boot)
          Positioned.fill(
            child: LoginWelcome(
              name: HosSmartMap.penggunaPaparan.value?.displayName ?? '',
              onContinue: () {
                final done = _welcomeDone;
                if (done != null && !done.isCompleted) done.complete();
              },
            ),
          ),
      ],
    );
  }

  Widget _phone(double top, double bottom, double plot) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      backgroundColor: _B.dark,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.45),
              radius: 1.1,
              colors: [Color(0xFF2E2010), _B.dark],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top (22-Nov-2026, design B): the logo over Malaysia in
                      // glowing gold dots, with signals from RISDA HQ.
                      // While the keyboard is open the logo hides and the
                      // map shrinks to the room left, so the card moves
                      // up and the boxes stay in view.
                      Expanded(
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: keyboard ? 0 : top + 110 + plot * 1.05,
                          ),
                          padding: EdgeInsets.only(
                            top: top + (keyboard ? 4 : 10),
                            bottom: keyboard ? 8 : 18,
                          ),
                          child: LoginDotMap(
                            compact: keyboard,
                            header: keyboard
                                ? const SizedBox.shrink()
                                : const SmRise(child: SmLogo(width: 84)),
                          ),
                        ),
                      ),
                      // Frosted glass card with the form, over the scene.
                      AnimatedSlide(
                        offset: Offset(0, _boot ? 1.1 : 0),
                        duration: const Duration(milliseconds: 650),
                        curve: Sm.easeInOut,
                        child: SmRise(
                          delay: const Duration(milliseconds: 180),
                          distance: 60,
                          child: Transform.translate(
                            offset: Offset.zero,
                            child: _glass(
                              bottom: bottom,
                              child: Column(
                                children: [
                                  // With the keyboard open the card keeps
                                  // only the title and the form, so the map
                                  // above still has room.
                                  Text(
                                    'Log masuk',
                                    style: Sm.round(
                                      size: keyboard ? 22 : 28,
                                      color: _B.ink,
                                    ),
                                  ),
                                  if (!keyboard) ...[
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Gunakan akaun rasmi RISDA anda',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: _B.soft,
                                      ),
                                    ),
                                  ],
                                  SizedBox(height: keyboard ? 12 : 20),
                                  // Keyed so hiding the lines around it while the keyboard is
                                  // open doesn't rebuild the boxes (that dropped focus
                                  // and closed the keyboard).
                                  KeyedSubtree(
                                    key: _formKey,
                                    child: _form(
                                      MediaQuery.sizeOf(context).width,
                                    ),
                                  ),
                                  if (!keyboard)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        22,
                                        14,
                                        14,
                                        0,
                                      ),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 440,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.shield_outlined,
                                              size: 14,
                                              color: _B.soft,
                                            ),
                                            const SizedBox(width: 6),
                                            const Text(
                                              'Sambungan selamat',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: _B.soft,
                                              ),
                                            ),
                                            const Spacer(),
                                            TextButton(
                                              onPressed: () =>
                                                  AppState.introSeen.value =
                                                      false,
                                              style: TextButton.styleFrom(
                                                foregroundColor: _B.brown,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                    ),
                                                textStyle: const TextStyle(
                                                  fontFamily: kNunito,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              child: const Text(
                                                'Lihat pengenalan',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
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
      ),
    );
  }

  /// The phone sign-in card: light cream, floating over the dark map.
  Widget _glass({required double bottom, required Widget child}) => Padding(
    padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(0, 22, 0, 8),
          decoration: BoxDecoration(
            color: _B.sheet,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _B.line),
          ),
          child: child,
        ),
      ),
    ),
  );

  /// The two boxes, Ingat saya, Lupa kata laluan and the gold button.
  Widget _form(double screenWidth) {
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          math.sin(_shake.value * 4 * math.pi) * 5 * (1 - _shake.value),
          0,
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FloatField(
                  label: 'No. Pekerja / No. KP',
                  icon: Icons.badge_outlined,
                  controller: _username,
                  enabled: !_loading,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _passwordFocus.requestFocus(),
                ),
                const SizedBox(height: 12),
                _FloatField(
                  label: 'Kata laluan',
                  icon: Icons.lock_outline_rounded,
                  controller: _password,
                  focusNode: _passwordFocus,
                  enabled: !_loading,
                  obscure: _obscure,
                  bad: _bad,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  trailing: IconButton(
                    tooltip: _obscure
                        ? 'Tunjuk kata laluan'
                        : 'Sembunyi kata laluan',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: _B.icon,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 16,
                          color: Sm.error,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Sm.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _setRemember(!_remember),
                        child: Row(
                          children: [
                            Transform.scale(
                              scale: 0.78,
                              alignment: Alignment.centerLeft,
                              child: Switch(
                                value: _remember,
                                onChanged: _setRemember,
                                activeThumbColor: Colors.white,
                                activeTrackColor: _B.brown,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor: _B.line,
                                trackOutlineColor: const WidgetStatePropertyAll(
                                  Colors.transparent,
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const Text(
                              'Ingat saya',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _B.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _forgot,
                        style: TextButton.styleFrom(
                          foregroundColor: _B.brown,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          textStyle: const TextStyle(
                            fontFamily: kNunito,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Lupa kata laluan?'),
                      ),
                    ],
                  ),
                ),
                // Width from the screen (a LayoutBuilder can't sit inside
                // the IntrinsicHeight above).
                Center(
                  child: SmGoldButton(
                    label: 'Log masuk',
                    arrow: false,
                    shine: true,
                    width: math.min(screenWidth - 44, 440.0),
                    loading: _loading,
                    onPressed: _filled ? _submit : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The photo of the RISDA building behind the logo. Until it is added to
/// the app (and listed in pubspec.yaml), the plain brown shows.

/// Colours of the phone Log masuk (brown and gold, design B).
class _B {
  _B._();

  // Phone, design B (22-Nov-2026): a beige card over the dark map.
  static const ink = Color(0xFF3A2814);
  static const soft = Color(0xFF7A6346);
  static const brown = Color(0xFF6B4A1F);
  static const icon = Color(0xFF8A6B3E);
  static const line = Color(0xFFE4D6B8);
  static const dark = Color(0xFF0F0A05);
  static const sheet = Color(0xFFF2E6D0);
}

const _inputStyle = TextStyle(
  fontSize: 13.5,
  fontWeight: FontWeight.w600,
  color: Sm.ink,
);

const _bare = InputDecoration(
  isDense: true,
  filled: false,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  contentPadding: EdgeInsets.only(top: 2),
);

/// One input with its small label above the text. Glows gold while the
/// officer is typing in it, and turns red after a refused login.
class _Field extends StatefulWidget {
  final String label;
  final IconData icon;
  final Widget child;
  final Widget? trailing;
  final bool bad;

  const _Field({
    required this.label,
    required this.icon,
    required this.child,
    this.trailing,
    this.bad = false,
  });

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final bad = widget.bad;
    return Focus(
      onFocusChange: (v) => setState(() => _focus = v),
      skipTraversal: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 58,
        padding: EdgeInsets.only(
          left: 14,
          right: widget.trailing == null ? 14 : 2,
        ),
        decoration: BoxDecoration(
          color: _focus ? Colors.white : Sm.fieldFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: bad
                ? Sm.error
                : _focus
                ? Sm.gold
                : Sm.line,
            width: bad || _focus ? 2 : 1,
          ),
          boxShadow: _focus
              ? const [
                  BoxShadow(
                    color: Color(0x1FA9790F),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Icon(widget.icon, size: 20, color: _focus ? Sm.goldDeep : Sm.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: Sm.muted,
                    ),
                  ),
                  widget.child,
                ],
              ),
            ),
            ?widget.trailing,
          ],
        ),
      ),
    );
  }
}

/// Left half of the desktop login: RISDA brand on the brown gradient, with
/// the three things the app does.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(gradient: headerGradient),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          Positioned(
            right: -120,
            bottom: -100,
            child: Opacity(
              opacity: 0.06,
              child: Image.asset(aset('assets/images/risda_logo.png'), width: 520),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(aset('assets/images/risda_logo.png'), height: 84),
                    const SizedBox(height: 24),
                    Text(
                      'SmartMap',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'RISDA · PPSKG · RPG · Agronomi',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: smartGold,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 36),
                    const _Feature(
                      icon: Icons.dashboard_outlined,
                      title: 'Dashboard',
                      text: 'Ringkasan lot getah mengikut negeri dan status',
                    ),
                    const _Feature(
                      icon: Icons.map_outlined,
                      title: 'Peta',
                      text: 'Lihat lot getah sebenar di atas peta',
                    ),
                    const _Feature(
                      icon: Icons.manage_search_outlined,
                      title: 'Cari & Kemaskini',
                      text: 'Lengkapkan status torehan dan tahun tanam',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _Feature({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: smartGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: smartGold.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, size: 20, color: smartGold),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white60,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A sign-in box whose label sits inside it and floats up while typing or
/// once filled. Gold ring while focused, red after a refused login.
class _FloatField extends StatefulWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool enabled;
  final bool obscure;
  final bool bad;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  const _FloatField({
    required this.label,
    required this.icon,
    required this.controller,
    this.focusNode,
    this.enabled = true,
    this.obscure = false,
    this.bad = false,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.trailing,
  });

  @override
  State<_FloatField> createState() => _FloatFieldState();
}

class _FloatFieldState extends State<_FloatField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    widget.controller.removeListener(_changed);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final up = focused || widget.controller.text.isNotEmpty;
    final bad = widget.bad;
    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 58,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: bad
                ? Sm.error
                : focused
                ? _B.brown
                : _B.line,
          ),
          boxShadow: [
            if (bad || focused)
              BoxShadow(
                color: bad
                    ? Sm.error.withValues(alpha: 0.1)
                    : _B.brown.withValues(alpha: 0.12),
                spreadRadius: 4,
              ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              left: 15,
              top: 0,
              bottom: 0,
              child: Icon(
                widget.icon,
                size: 20,
                color: focused ? _B.brown : _B.icon,
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Sm.ease,
              left: 46,
              top: up ? 9 : 19,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                curve: Sm.ease,
                style: TextStyle(
                  fontFamily: kNunito,
                  fontSize: up ? 10 : 13,
                  fontWeight: up ? FontWeight.w600 : FontWeight.w500,
                  color: _B.soft,
                ),
                child: Text(widget.label),
              ),
            ),
            Positioned(
              left: 46,
              right: widget.trailing == null ? 14 : 48,
              top: 24,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                enabled: widget.enabled,
                obscureText: widget.obscure,
                autofillHints: widget.autofillHints,
                textInputAction: widget.textInputAction,
                onSubmitted: widget.onSubmitted,
                cursorColor: _B.brown,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _B.ink,
                ),
                decoration: const InputDecoration.collapsed(hintText: ''),
              ),
            ),
            if (widget.trailing != null)
              Positioned(
                right: 4,
                top: 0,
                bottom: 0,
                child: Center(child: widget.trailing),
              ),
          ],
        ),
      ),
    );
  }
}
