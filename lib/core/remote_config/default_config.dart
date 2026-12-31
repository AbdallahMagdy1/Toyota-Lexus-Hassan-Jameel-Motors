/// The bundled remote-config defaults, one entry per brand
/// (docs/REMOTE_CONFIG_SPEC.md §4.1). Same content as
/// `assets/config/default_config.json` (test/remote_config/
/// default_config_test.dart keeps the two equal); embedded as Dart so the
/// first frame never waits on an asset read.
///
/// Empty on purpose: no flag override, no theme, no popup, the default home
/// order and no version rule — with these the app is exactly today's app.
const Map<String, Map<String, Object?>> kDefaultRemoteConfig = {
  'toyota': {
    'schemaVersion': 1,
    'configVersion': 'bundled',
    'flags': <String, Object?>{},
    'themes': <Object?>[],
    'popupSettings': {'maxPerSession': 1},
    'popups': <Object?>[],
    'home': {'sections': <Object?>[]},
    'content': <String, Object?>{},
  },
  'lexus': {
    'schemaVersion': 1,
    'configVersion': 'bundled',
    'flags': <String, Object?>{},
    'themes': <Object?>[],
    'popupSettings': {'maxPerSession': 1},
    'popups': <Object?>[],
    'home': {'sections': <Object?>[]},
    'content': <String, Object?>{},
  },
};
