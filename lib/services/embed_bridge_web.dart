import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Hears messages of [jenis] from SmartMap's page around the app
/// (resources/views/ppskg/index.blade.php), and only from that page.
void _listen(String jenis, void Function(JSObject message) onMessage) {
  web.window.addEventListener(
    'message',
    ((web.MessageEvent e) {
      if (e.origin != web.window.location.origin) return;
      final data = e.data;
      if (data == null || !data.isA<JSObject>()) return;
      final message = data as JSObject;
      if (message.getProperty<JSAny?>('jenis'.toJS).dartify() == jenis) {
        onMessage(message);
      }
    }).toJS,
  );
}

/// Follows SmartMap's light/dark switch.
void listenForTheme(void Function(bool dark) onChange) => _listen(
  'ppskg-tema',
  (m) => onChange(m.getProperty<JSAny?>('gelap'.toJS).dartify() == true),
);

/// Follows a click on one of PPSKG's sub-modules in SmartMap's sidebar.
void listenForTab(void Function(String tab) onChange) => _listen(
  'ppskg-buka-tab',
  (m) => onChange('${m.getProperty<JSAny?>('tab'.toJS).dartify()}'),
);

/// Reloads the whole SmartMap page, which sends a signed-out officer to its
/// login screen and back here afterwards.
void reloadSmartMapPage() => web.window.parent?.location.reload();
