import 'package:flutter/material.dart';

import '../services/arcgis_service.dart';

/// State shared between tabs, so choosing a state on the Dashboard also
/// moves the Map and vice versa.
class AppState {
  AppState._();

  /// The selected state (NEGERI value), or null for all of Malaysia.
  static final negeri = ValueNotifier<String?>(null);

  /// Every state with its national lot count, for the state picker.
  /// Includes 'Tiada data' so the all-Malaysia total matches.
  static final negeriOptions = ValueNotifier<List<GroupStat>>([]);

  /// Light or dark mode, chosen with the switch in the sidebar, the
  /// profile panel or the sun/moon button.
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

  /// The app open on the phone after signing in: null for the app list
  /// (Pilih Aplikasi), 'ppskg' for PPSKG. RPG and Agronomi come later.
  static final app = ValueNotifier<String?>(null);

  /// The PPSKG tab to open on (0 Dashboard, 1 Peta, 2 Cari & Kemaskini),
  /// set by the quick buttons on the app list. Read once when PPSKG opens.
  static int ppskgTab = 0;

  /// Whether the Pengenalan (onboarding) pages have been passed. Shown the
  /// first time the app is opened on a phone (remembered there), and again
  /// from "Lihat pengenalan" on Log masuk.
  static final introSeen = ValueNotifier<bool>(true);

  /// True while Log masuk plays its hand-over animation after signing in,
  /// so the app list waits until it ends.
  static final holdLogin = ValueNotifier<bool>(false);

  /// A PPSKG tab to switch to (0 Dashboard, 1 Peta, 2 Cari & Kemaskini,
  /// 3 Profil), asked for from inside a tab, e.g. the avatar or a Profil row.
  /// HomeShell switches and sets it back to null.
  static final tabDiminta = ValueNotifier<int?>(null);

  /// Which list Cari & Kemaskini should open, asked for from Profil:
  /// 'draf' or 'sejarah'. Cari & Kemaskini opens it and sets it back to null.
  static final cariPaparan = ValueNotifier<String?>(null);
}
