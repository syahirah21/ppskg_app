import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../hos_smartmap.dart' show HosSmartMap;
import '../services/auth_service.dart';
import '../services/draft_service.dart';
import '../services/embed.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/apps_button.dart';
import '../widgets/profile_drawer.dart' show confirmLogout, fmtLoginAt;
import '../widgets/smartmap_look.dart';

/// The profile panel that slides in from the right (after Syahirah's
/// reference, 25-Nov-2026): the officer at the top, then plain rows in
/// groups split by thin lines (no boxes): Maklumat pegawai, Aktiviti saya,
/// Mod gelap, then Tukar aplikasi and Log keluar at the end.
class ProfileDrawer extends StatelessWidget {
  /// Opened from Pilih Modul: no PPSKG work (drafts, lots sent), which
  /// belongs to PPSKG's tabs.
  final bool dariPilihModul;

  const ProfileDrawer({super.key, this.dariPilihModul = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final dalamPpskg = !dariPilihModul && AuthService.user.value != null;
    final bolehTukar = !kEmbedded && AppState.app.value != null;

    final kumpulan = <List<Widget>>[
      [
        ValueListenableBuilder<AuthUser?>(
          valueListenable: HosSmartMap.penggunaPaparan,
          builder: (context, u, _) {
            String nilai(String? v) =>
                (v ?? '').trim().isEmpty ? '-' : v!.trim();
            return Column(
              children: [
                _Maklumat(
                  ikon: Icons.apartment_rounded,
                  label: 'Pejabat',
                  nilai: nilai(u?.pejabat),
                ),
                _Maklumat(
                  ikon: Icons.place_outlined,
                  label: 'Negeri',
                  nilai: nilai(u?.negeri),
                ),
                _Maklumat(
                  ikon: Icons.mail_outline_rounded,
                  label: 'Emel',
                  nilai: nilai(u?.emel),
                ),
                _Maklumat(
                  ikon: Icons.schedule_rounded,
                  label: 'Log masuk',
                  nilai: u == null ? '-' : fmtLoginAt(u.loginAt),
                ),
              ],
            );
          },
        ),
      ],
      if (dalamPpskg)
        [
          ValueListenableBuilder(
            valueListenable: DraftService.drafts,
            builder: (context, drafts, _) => _Baris(
              ikon: Icons.edit_note_rounded,
              tajuk: 'Draf belum dihantar',
              bilangan: drafts.length,
              onTap: () => _bukaCari(context, 'draf'),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: DraftService.history,
            builder: (context, sejarah, _) => _Baris(
              ikon: Icons.task_alt_rounded,
              tajuk: 'Lot dikemaskini',
              bilangan: sejarah.length,
              onTap: () => _bukaCari(context, 'sejarah'),
            ),
          ),
        ],
      [
        ValueListenableBuilder<ThemeMode>(
          valueListenable: AppState.themeMode,
          builder: (context, mode, _) {
            final hidup = mode == ThemeMode.dark;
            void tukar(bool v) {
              HapticFeedback.selectionClick();
              AppState.themeMode.value = v ? ThemeMode.dark : ThemeMode.light;
            }

            return _Baris(
              ikon: Icons.dark_mode_outlined,
              tajuk: 'Mod gelap',
              onTap: () => tukar(!hidup),
              hujung: Switch(
                value: hidup,
                onChanged: tukar,
                activeTrackColor: smartGreen,
              ),
            );
          },
        ),
        if (bolehTukar)
          _Baris(
            ikon: Icons.apps_rounded,
            tajuk: 'Tukar aplikasi',
            onTap: () {
              Navigator.pop(context);
              AppsButton.openList();
            },
          ),
      ],
    ];

    final lebar = MediaQuery.sizeOf(context).width;
    // Starts below the status bar, level with the top of the PPSKG page,
    // rather than running up under the clock and camera.
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Drawer(
        width: lebar < 400 ? lebar * 0.86 : 340,
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          // The status bar stays over the dimmed brown page.
          value: SystemUiOverlayStyle.light,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SmRise(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          tooltip: 'Tutup',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: smartMuted,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      _Pegawai(dariPilihModul: dariPilihModul),
                      for (final rows in kumpulan) ...[
                        Divider(height: 33, color: scheme.outlineVariant),
                        ...rows,
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, bottom + 16),
                child: _Baris(
                  ikon: Icons.logout_rounded,
                  tajuk: 'Log keluar',
                  warna: smartRed,
                  anakPanah: false,
                  onTap: () => confirmLogout(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Closes the panel and opens Cari & Kemaskini on the list asked for.
  static void _bukaCari(BuildContext context, String paparan) {
    Navigator.pop(context);
    AppState.cariPaparan.value = paparan;
    AppState.tabDiminta.value = 2;
  }
}

/// The officer: avatar with the connection dot, name, jawatan, and a small
/// line saying whether they're online and may update lots.
class _Pegawai extends StatelessWidget {
  final bool dariPilihModul;

  const _Pegawai({required this.dariPilihModul});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Pilih Modul knows the connection from the combined app's last check;
    // inside PPSKG, from its own requests.
    final talian = Listenable.merge([
      DraftService.online,
      HosSmartMap.luarTalian,
      HosSmartMap.penggunaPaparan,
    ]);
    return ListenableBuilder(
      listenable: talian,
      builder: (context, _) {
        final u = HosSmartMap.penggunaPaparan.value;
        final dalamTalian = dariPilihModul
            ? !HosSmartMap.luarTalian.value
            : DraftService.online.value;
        final ppskg = AuthService.user.value;
        final jawatan = (u?.jawatan ?? '').trim();
        final status = [
          dalamTalian ? 'Dalam talian' : 'Luar talian',
          if (ppskg != null)
            ppskg.canEdit ? 'Boleh kemaskini lot' : 'Lihat sahaja',
        ].join(' · ');
        return Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Sm.goldSoft, Sm.gold],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    u?.initials ?? '?',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: smartInk,
                    ),
                  ),
                ),
                Positioned(
                  right: 1,
                  bottom: 1,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dalamTalian ? smartGreen : smartMuted,
                      border: Border.all(color: scheme.surface, width: 2.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u?.displayName ?? '-',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
                  ),
                  if (jawatan.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      jawatan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: smartMuted),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: dalamTalian ? smartGreen : smartMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The round grey icon every row starts with (red for Log keluar).
class _Ikon extends StatelessWidget {
  final IconData ikon;
  final Color? warna;

  const _Ikon(this.ikon, {this.warna});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: warna?.withValues(alpha: 0.10) ?? scheme.surfaceContainerHighest,
      ),
      child: Icon(ikon, size: 18, color: warna ?? smartMuted),
    );
  }
}

/// One row: the round icon, the words, then a count, a switch or an arrow.
class _Baris extends StatelessWidget {
  final IconData ikon;
  final String tajuk;

  /// Colours the icon and words (red for Log keluar).
  final Color? warna;

  /// A number before the arrow (drafts, lots sent).
  final int? bilangan;

  /// Shown on the right instead of the arrow (a switch).
  final Widget? hujung;

  final bool anakPanah;
  final VoidCallback? onTap;

  const _Baris({
    required this.ikon,
    required this.tajuk,
    this.warna,
    this.bilangan,
    this.hujung,
    this.anakPanah = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Row(
          children: [
            _Ikon(ikon, warna: warna),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                tajuk,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: warna,
                ),
              ),
            ),
            if (bilangan != null)
              Text(
                '$bilangan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: bilangan! > 0 ? smartGoldDeep : smartMuted,
                ),
              ),
            ?hujung,
            if (hujung == null && onTap != null && anakPanah)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: smartMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One line of Maklumat pegawai: the round icon, the label above, the value
/// below in full (long office names and emails wrap rather than cut off).
class _Maklumat extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;

  const _Maklumat({
    required this.ikon,
    required this.label,
    required this.nilai,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        _Ikon(ikon),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11.5, color: smartMuted),
              ),
              Text(
                nilai,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
