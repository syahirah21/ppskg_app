/// True in the website build that runs inside SmartMap (see
/// deploy\publish_smartmap.bat). That build signs in with the SmartMap
/// session and reads its data through SmartMap, not from ArcGIS directly.
/// The phone app and the standalone website leave this false.
const bool kEmbedded = bool.fromEnvironment('SMARTMAP_EMBED');
