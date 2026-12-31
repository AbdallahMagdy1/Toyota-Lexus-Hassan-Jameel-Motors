import 'dart:js_interop';

@JS('navigator.share')
external JSFunction? get _shareFn;

@JS('navigator.share')
external JSPromise<JSAny?> _share(JSObject data);

/// The browser's Web Share API; false only when the browser lacks it.
/// A dismissed sheet still counts as handled (no clipboard fallback).
Future<bool> platformShare(String text) async {
  if (_shareFn == null) return false;
  try {
    await _share({'text': text}.jsify()! as JSObject).toDart;
  } catch (_) {
    // AbortError (dismissed) — nothing else to do.
  }
  return true;
}
