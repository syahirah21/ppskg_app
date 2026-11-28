// The profile panel at common phone widths, light and dark: no overflow or other layout
// error. With SIMPAN_RUPA=1 in the environment it also writes a PNG of each to
// build/rupa/ (real Nunito and icons), to look at the design without a phone.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppskg_app/screens/profile_screen.dart';
import 'package:ppskg_app/services/auth_service.dart';
import 'package:ppskg_app/theme.dart';

const _saiz = [Size(360, 740), Size(393, 851), Size(412, 915)];

Future<void> _muatFon(String nama, List<String> fail) async {
  final fon = FontLoader(nama);
  for (final f in fail) {
    fon.addFont(File(f).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await fon.load();
}

Future<void> _lukis(WidgetTester tester, Brightness cahaya, Size saiz) async {
  tester.view.physicalSize = saiz * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final kunci = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(
    key: kunci,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(cahaya),
      // The panel as it sits when slid in, over a dimmed page.
      home: const Scaffold(
        backgroundColor: Color(0xFF6E665E),
        body: Align(alignment: Alignment.centerRight, child: ProfileDrawer()),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  if (Platform.environment['SIMPAN_RUPA'] != '1') return;
  final rb = tester.renderObject<RenderRepaintBoundary>(find.byKey(kunci));
  final png = await tester.runAsync(() async {
    final img = await rb.toImage(pixelRatio: 2);
    return img.toByteData(format: ui.ImageByteFormat.png);
  });
  final fail = File('build/rupa/profil-${cahaya.name}-${saiz.width.toInt()}.png');
  fail.parent.createSync(recursive: true);
  fail.writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  setUpAll(() async {
    await _muatFon('Nunito', [
      for (final w in [400, 500, 600, 700, 800]) 'assets/fonts/Nunito-$w.ttf',
    ]);
    // The Material icons, when the Flutter SDK's copy is where flutter_test runs from.
    final ikon = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (ikon.existsSync()) await _muatFon('MaterialIcons', [ikon.path]);
    AuthService.user.value = AuthUser(
      username: '1',
      displayName: 'ZAINAB BINTI AHMAD',
      jawatan: 'Penolong Pegawai Pembangunan',
      pejabat: 'RISDA Daerah Besut',
      negeri: 'Terengganu',
      emel: 'zainab@risda.gov.my',
      loginAt: DateTime(2026, 11, 25, 9, 5),
    );
  });

  for (final s in _saiz) {
    for (final c in Brightness.values) {
      testWidgets('profil ${c.name} ${s.width.toInt()}', (t) => _lukis(t, c, s));
    }
  }
}
