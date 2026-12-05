// The Admin SDK multicast endpoint consumes registration tokens.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../domain/account.dart';

bool get nativeGoogle =>
    !kIsWeb &&
    [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    ].contains(defaultTargetPlatform);
bool get pushSupported =>
    kIsWeb ||
    [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    ].contains(defaultTargetPlatform);

class FirebaseAccounts implements Accounts {
  FirebaseAccounts(this.auth, this.db);
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  Future<void>? _googleInit;
  StreamSubscription<String>? _refresh;
  @override
  Stream<Account?> watch() => auth.idTokenChanges().asyncMap((u) async {
    if (u == null || u.isAnonymous) return null;
    final token = await u.getIdTokenResult();
    return Account(
      u.uid,
      u.displayName ?? u.email ?? 'Resident',
      admin: token.claims?['admin'] == true,
    );
  });
  Future<void> _profile(UserCredential result) async {
    final u = result.user!;
    final ref = db.collection('users').doc(u.uid);
    final admin = (await u.getIdTokenResult()).claims?['admin'] == true;
    await db.runTransaction((tx) async {
      final doc = await tx.get(ref);
      tx.set(ref, {
        'name': u.displayName ?? 'Resident',
        'email': u.email ?? '',
        'role': admin ? 'admin' : 'resident',
        if (!doc.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<void> email(
    String email,
    String password, {
    required bool register,
  }) async {
    await _profile(
      register
          ? await auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            )
          : await auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            ),
    );
  }

  @override
  Future<void> google() async {
    if (kIsWeb) {
      await _profile(await auth.signInWithPopup(GoogleAuthProvider()));
      return;
    }
    if (!nativeGoogle)
      throw UnsupportedError('Use email sign-in on this platform.');
    await (_googleInit ??= GoogleSignIn.instance.initialize());
    final account = await GoogleSignIn.instance.authenticate();
    await _profile(
      await auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: account.authentication.idToken),
      ),
    );
  }

  @override
  Future<void> demoSignIn({required bool staff}) =>
      throw UnsupportedError('Demo profiles are only available in local mode.');
  Future<void> _saveToken(String uid, String token) async {
    if (auth.currentUser?.uid != uid) return;
    final key = base64Url.encode(utf8.encode(token));
    await db.collection('users').doc(uid).collection('devices').doc(key).set({
      'token': token,
    });
  }

  @override
  Future<bool> enableNotifications() async {
    if (!pushSupported) return false;
    final uid = auth.currentUser!.uid;
    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission();
    if (![
      AuthorizationStatus.authorized,
      AuthorizationStatus.provisional,
    ].contains(permission.authorizationStatus))
      return false;
    const vapid = String.fromEnvironment('FCM_VAPID_KEY');
    final token = await messaging.getToken(
      vapidKey: kIsWeb && vapid.isNotEmpty ? vapid : null,
    );
    if (token == null) return false;
    await _saveToken(uid, token);
    await _refresh?.cancel();
    _refresh = messaging.onTokenRefresh.listen(
      (t) => unawaited(
        _saveToken(
          uid,
          t,
        ).catchError((Object e) => debugPrint('Token refresh failed: $e')),
      ),
    );
    return true;
  }

  @override
  Future<void> signOut() async {
    await _refresh?.cancel();
    if (pushSupported && auth.currentUser != null) {
      // Only revoke an existing subscription; avoid requesting permission during sign-out.
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        const vapid = String.fromEnvironment('FCM_VAPID_KEY');
        final token = await FirebaseMessaging.instance.getToken(
          vapidKey: kIsWeb && vapid.isNotEmpty ? vapid : null,
        );
        if (token != null)
          await db
              .collection('users')
              .doc(auth.currentUser!.uid)
              .collection('devices')
              .doc(base64Url.encode(utf8.encode(token)))
              .delete();
        await FirebaseMessaging.instance.deleteToken();
      }
    }
    await auth.signOut();
  }
}
