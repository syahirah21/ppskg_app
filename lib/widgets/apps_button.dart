import 'package:flutter/material.dart';

import '../hos_smartmap.dart' show HosSmartMap;
import '../services/embed.dart';
import '../state/app_state.dart';

/// The ☷ button at the top of PPSKG's screens on the phone: back to the
/// SmartMap app list (Pilih Aplikasi). Inside SmartMap's website there is no
/// app list, so it is left out there.
class AppsButton extends StatelessWidget {
  /// Light button on a map instead of the see-through one on a dark header.
  final bool onMap;

  const AppsButton({super.key, this.onMap = false});

  /// Inside the combined SmartMap app, its Pilih Modul (hos_smartmap.dart).
  static void openList() => HosSmartMap.aktif
      ? HosSmartMap.tukarModul?.call()
      : AppState.app.value = null;

  @override
  Widget build(BuildContext context) {
    if (kEmbedded) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Tooltip(
      message: 'Aplikasi SmartMap',
      child: Material(
        color: onMap
            ? theme.colorScheme.surface
            : Colors.white.withValues(alpha: 0.12),
        shape: CircleBorder(
          side: BorderSide(
            color: onMap ? theme.colorScheme.outlineVariant : Colors.white24,
          ),
        ),
        elevation: onMap ? 2 : 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: openList,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              Icons.apps_rounded,
              size: 22,
              color: onMap ? theme.colorScheme.onSurface : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
