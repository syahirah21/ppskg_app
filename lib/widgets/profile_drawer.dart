import 'package:flutter/material.dart';
import '../hos_smartmap.dart' show HosSmartMap;

import '../services/auth_service.dart';
import '../theme.dart';

// The side profile panel was replaced by the Profil tab on 25-Nov-2026
// (screens/profile_screen.dart). What both still share lives here.

/// Round gold avatar with the signed-in officer's initials, for the
/// Dashboard header. Tapping it opens Profil.
class ProfileAvatarButton extends StatelessWidget {
  final VoidCallback onTap;

  const ProfileAvatarButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthUser?>(
      valueListenable: HosSmartMap.penggunaPaparan,
      builder: (context, user, _) => Tooltip(
        message: 'Profil',
        child: Material(
          color: smartGold,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.white24, width: 2),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child: Text(
                  user?.initials ?? '?',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: smartInk, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// E.g. "Hari ini, 3:05 PTG" (PG before noon, PTG after).
String fmtLoginAt(DateTime t) {
  final now = DateTime.now();
  final today = t.year == now.year && t.month == now.month && t.day == now.day;
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  final time = '$h:$m ${t.hour < 12 ? 'PG' : 'PTG'}';
  return today ? 'Hari ini, $time' : '${t.day}/${t.month}/${t.year}, $time';
}

/// Asks before signing out, so a stray tap doesn't drop the officer back
/// to the login page.
Future<void> confirmLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Log keluar?'),
      content: Text(
        'Anda log masuk sebagai ${HosSmartMap.penggunaPaparan.value?.displayName ?? '-'}.'
        // Inside the combined app one sign-in covers every module.
        '${HosSmartMap.aktif ? '\n\nAnda akan log keluar daripada semua modul. '
                  'Draf yang belum dihantar kekal di telefon ini.' : ''}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Log keluar'),
        ),
      ],
    ),
  );
  // Inside the combined app this signs out of every module.
  if (ok == true) {
    HosSmartMap.aktif ? HosSmartMap.keluar?.call() : AuthService.logout();
  }
}
