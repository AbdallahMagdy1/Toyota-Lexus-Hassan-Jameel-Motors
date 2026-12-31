import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../../features/auth/domain/app_user.dart';
import '../constants/api_paths.dart';
import '../network/api_client.dart';
import '../storage/local_store.dart';

/// The account this phone can sign back in to with Face ID / fingerprint
/// (what the sign-in screen's «continue as …» shows).
final class BiometricAccount {
  const BiometricAccount({
    required this.userId,
    required this.guid,
    this.nameAr,
    this.nameEn,
    this.phone,
  });

  factory BiometricAccount.fromJson(Map<String, dynamic> j) => BiometricAccount(
    userId: (j['userId'] as num?)?.toInt() ?? 0,
    guid: '${j['guid'] ?? ''}',
    nameAr: j['nameAr'] as String?,
    nameEn: j['nameEn'] as String?,
    phone: j['phone'] as String?,
  );

  final int userId;
  final String guid;
  final String? nameAr;
  final String? nameEn;
  final String? phone;

  String name(String lang) =>
      ((lang == 'ar' ? nameAr : nameEn) ?? nameEn ?? nameAr ?? '').trim();

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'guid': guid,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'phone': phone,
  };
}

enum BiometricSignInError {
  /// The prompt was cancelled or the face / finger didn't match.
  cancelled,

  /// Nothing set up on this phone (or it was turned off / revoked).
  notEnrolled,

  /// The server no longer accepts this phone's key (turned off elsewhere,
  /// too many wrong keys, account removed) — set it up again.
  revoked,
  network,
}

/// Sign in with Face ID / fingerprint, passkey-style (32_App_BiometricSignIn):
///  - [enroll] (Settings switch, signed in, after the biometric prompt): a
///    random 256-bit device key goes to the Keychain / Keystore and is
///    registered with the server, which keeps only its SHA-256.
///  - [signIn]: the biometric prompt releases the key, the server checks it
///    and answers with the same user payload as an OTP sign-in; the key is
///    rotated on every sign-in, so a copied key stops working.
///  - Signing out keeps the key; [disable] (switch off, account deleted,
///    another account signing in on this phone) revokes and deletes it.
final class BiometricSignIn {
  BiometricSignIn(this._api, this._store);

  final ApiClient _api;
  final LocalStore _store;
  final LocalAuthentication _local = LocalAuthentication();

  // Same protection as the session itself: this device only, never in a
  // backup, readable once the phone was unlocked after boot.
  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  static const _kDevice = 'hj_bio_device';
  static const _kKey = 'hj_bio_key';
  static const _kAccount = 'hj_bio_account';

  /// The account set up on this phone; null when there is none.
  final ValueNotifier<BiometricAccount?> account = ValueNotifier(null);
  Future<BiometricAccount?>? _loading;

  /// True while an [enroll] / [disable] is running. Both go through
  /// [_serial], so a quick on → off → on of the Settings switch runs in
  /// order instead of racing (an enroll finishing after a disable would
  /// leave a key the user turned off).
  final ValueNotifier<bool> busy = ValueNotifier(false);
  Future<void> _pending = Future.value();
  int _ops = 0;

  Future<T> _serial<T>(Future<T> Function() op) {
    _ops++;
    busy.value = true;
    final run = _pending.then((_) => op());
    _pending = run.then<void>((_) {}, onError: (_) {}).whenComplete(() {
      if (--_ops == 0) busy.value = false;
    });
    return run;
  }

  /// Reads the set-up account once (cheap afterwards).
  Future<BiometricAccount?> load() => _loading ??= _read();

  Future<BiometricAccount?> _read() async {
    try {
      final raw = await _secure.read(key: _kAccount);
      final key = await _secure.read(key: _kKey);
      if (raw != null && key != null) {
        account.value = BiometricAccount.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return account.value;
  }

  /// Face ID / fingerprint is set up on the device.
  Future<bool> supported() async {
    try {
      return await _local.isDeviceSupported() &&
          (await _local.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static String _randomKey() {
    final r = Random.secure();
    return base64UrlEncode(
      List<int>.generate(32, (_) => r.nextInt(256)),
    ).replaceAll('=', '');
  }

  /// The stored device id, or null when none was ever created (sign-in
  /// must not invent one — the server would not know it).
  Future<String?> _storedDeviceId() async {
    final id = await _secure.read(key: _kDevice);
    return id == null || id.length < 32 ? null : id;
  }

  Future<String> _deviceId() async {
    var id = await _secure.read(key: _kDevice);
    if (id == null || id.length < 32) {
      id = _randomKey();
      await _secure.write(key: _kDevice, value: id);
    }
    return id;
  }

  /// Turns biometric sign-in on for [user] on this phone. The caller has
  /// already confirmed with the biometric prompt (the Settings switch).
  Future<bool> enroll(AppUser user) => _serial(() => _enroll(user));

  Future<bool> _enroll(AppUser user) async {
    try {
      final device = await _deviceId();
      final key = _randomKey();
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.biometricEnroll,
        body: {
          'userId': user.userId,
          'guid': user.guid,
          'deviceId': device,
          'token': key,
          'platform': Platform.isIOS ? 'ios' : 'android',
          'deviceName': Platform.isIOS ? 'iPhone' : 'Android',
        },
      );
      if (res.data?['ok'] != true) return false;
      final acc = BiometricAccount(
        userId: user.userId,
        guid: user.guid,
        nameAr: user.displayName('ar'),
        nameEn: user.displayName('en'),
        phone: user.phone,
      );
      await _secure.write(key: _kKey, value: key);
      await _secure.write(key: _kAccount, value: jsonEncode(acc.toJson()));
      account.value = acc;
      _loading = Future.value(acc);
      return true;
    } on DioException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Face ID / fingerprint, then the server: the signed-in user (already
  /// saved as the session, like an OTP sign-in) or why not.
  Future<(AppUser?, BiometricSignInError?)> signIn(String reason) async {
    final acc = await load();
    String? key;
    try {
      key = await _secure.read(key: _kKey);
    } catch (_) {}
    if (acc == null || key == null) {
      return (null, BiometricSignInError.notEnrolled);
    }

    bool ok;
    try {
      ok = await _local.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      ok = false;
    }
    if (!ok) return (null, BiometricSignInError.cancelled);

    String? device;
    try {
      device = await _storedDeviceId();
    } catch (_) {}
    if (device == null) return (null, BiometricSignInError.notEnrolled);

    final next = _randomKey();
    Map<String, dynamic>? data;
    int? status;
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiPaths.biometricSignIn,
        body: {'deviceId': device, 'token': key, 'newToken': next},
      );
      data = res.data;
      status = res.statusCode;
    } catch (_) {
      // Dio, a bad payload, anything: never escape to the sign-in screen.
      return (null, BiometricSignInError.network);
    }
    try {
      if (status == 200 && data != null && data['guid'] != null) {
        final user = AppUser.fromJson(data);
        // The server has rotated to [next]; if this write were lost the
        // server still accepts the previous key once — so a storage error
        // here must not fail an otherwise good sign-in.
        try {
          await _secure.write(key: _kKey, value: next);
        } catch (_) {}
        await _store.setUser(user.toJson());
        return (user, null);
      }
      if (status == 401) {
        await _forget();
        return (null, BiometricSignInError.revoked);
      }
    } catch (_) {}
    return (null, BiometricSignInError.network);
  }

  /// Turns it off on this phone: revoked on the server (best effort) and
  /// the key deleted here.
  Future<void> disable() => _serial(_disable);

  Future<void> _disable() async {
    final acc = await load();
    try {
      final device = await _secure.read(key: _kDevice);
      if (acc != null && device != null) {
        await _api.post<Map<String, dynamic>>(
          ApiPaths.biometricRevoke,
          body: {'userId': acc.userId, 'guid': acc.guid, 'deviceId': device},
        );
      }
    } catch (_) {}
    await _forget();
  }

  /// A different account signed in on this phone: the previous account's
  /// Face ID sign-in stops here (one account per phone).
  Future<void> onSignedIn(AppUser user) async {
    final acc = await load();
    if (acc != null && acc.userId != user.userId) await disable();
  }

  Future<void> _forget() async {
    try {
      await _secure.delete(key: _kKey);
      await _secure.delete(key: _kAccount);
    } catch (_) {}
    account.value = null;
    _loading = Future.value(null);
  }
}
