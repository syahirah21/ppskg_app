import 'package:flutter/material.dart';

import '../theme.dart';

/// A small choice inside one of Cari & Kemaskini's main tabs (Semua, Tiada
/// status, Pasti, Draf...), on the light page under the header. The count
/// bubble is left out while [count] is null and [showCount] is false.
class SubChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final int? count;
  final bool showCount;
  final bool selected;
  final VoidCallback onTap;

  const SubChip({
    super.key,
    required this.label,
    this.icon,
    this.count,
    this.showCount = true,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fg = selected
        ? smartInk
        : (dark ? Colors.white70 : theme.colorScheme.onSurface);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? smartGold : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? smartGold : theme.colorScheme.outlineVariant,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: smartGold.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (showCount || count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? smartInk.withValues(alpha: 0.12)
                          : theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      count == null ? '…' : fmtInt(count!),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
