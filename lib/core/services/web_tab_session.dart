import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'tab_storage_stub.dart'
    if (dart.library.js_interop) 'tab_storage_web.dart';

class WebTabSession {
  static const _userKey = 'bloom.auth.tabUser';
  static const _roleKey = 'bloom.auth.tabRole';
  static final _dashboard = ValueNotifier<({String uid, String role})?>(null);
  static ValueListenable<({String uid, String role})?> get dashboard =>
      _dashboard;
  static bool _initialized = false;

  static Future<void> initialize(FirebaseAuth auth) async {
    if (_initialized) return;
    await auth.setPersistence(Persistence.SESSION);
    final restored = await auth.authStateChanges().first;
    var uid = restored?.uid;
    // Firebase can migrate an old browser-wide login into this tab at startup.
    if (uid != null && readTabValue(_userKey) != uid) {
      await auth.signOut();
      uid = null;
    }
    if (uid == null) {
      writeTabValue(_userKey, null);
      writeTabValue(_roleKey, null);
    } else if (readTabValue(_roleKey) case final String role) {
      _dashboard.value = (uid: uid, role: role);
    }

    auth.authStateChanges().listen((user) {
      if (uid == user?.uid) return;
      uid = user?.uid;
      writeTabValue(_userKey, uid);
      writeTabValue(_roleKey, null);
      _dashboard.value = null;
    });
    _initialized = true;
  }

  static void selectDashboard(String uid, String role) {
    writeTabValue(_roleKey, role);
    _dashboard.value = (uid: uid, role: role);
  }
}
