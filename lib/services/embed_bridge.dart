/// Talking to the SmartMap page around the app. Does nothing off the web.
library;

export 'embed_bridge_stub.dart'
    if (dart.library.js_interop) 'embed_bridge_web.dart';
