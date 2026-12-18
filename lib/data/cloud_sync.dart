import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firestore_store.dart';

class CloudSync {
  CloudSync._();
  static final CloudSync instance = CloudSync._();

  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  bool configured = false;
  bool googleInitialized = false;
  String status = 'Firebase setup बाकी';
  String? setupError;

  User? get user => _auth?.currentUser;
  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? Stream<User?>.value(null);

  Future<void> initialize() async {
    const apiKey = String.fromEnvironment(
      'FIREBASE_API_KEY',
      defaultValue: 'AIzaSyCgfhRkDUgGSB5U7UrMNMuQRQn4XbExi-M',
    );
    const appId = String.fromEnvironment(
      'FIREBASE_APP_ID',
      defaultValue: '1:523647124551:web:6cb54fb42cab6ef5111d62',
    );
    const senderId = String.fromEnvironment(
      'FIREBASE_SENDER_ID',
      defaultValue: '523647124551',
    );
    const projectId = String.fromEnvironment(
      'FIREBASE_PROJECT_ID',
      defaultValue: 'shetkari-4a241',
    );
    const authDomain = String.fromEnvironment(
      'FIREBASE_AUTH_DOMAIN',
      defaultValue: 'shetkari-4a241.firebaseapp.com',
    );
    const storageBucket = String.fromEnvironment(
      'FIREBASE_STORAGE_BUCKET',
      defaultValue: 'shetkari-4a241.firebasestorage.app',
    );
    const measurementId = String.fromEnvironment(
      'FIREBASE_MEASUREMENT_ID',
      defaultValue: 'G-8DSW2VYH2B',
    );
    const webClientId = String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
      defaultValue:
          '523647124551-i9foki62rau0qhp354hb3ii080u07crd.apps.googleusercontent.com',
    );

    try {
      if (Firebase.apps.isEmpty) {
        final hasDartOptions =
            apiKey.isNotEmpty &&
            appId.isNotEmpty &&
            senderId.isNotEmpty &&
            projectId.isNotEmpty;
        if (!kIsWeb) {
          // Android uses native app options generated from google-services.json.
          await Firebase.initializeApp();
        } else if (hasDartOptions) {
          await Firebase.initializeApp(
            options: FirebaseOptions(
              apiKey: apiKey,
              appId: appId,
              messagingSenderId: senderId,
              projectId: projectId,
              authDomain: authDomain.isEmpty ? null : authDomain,
              storageBucket: storageBucket.isEmpty ? null : storageBucket,
              measurementId: measurementId.isEmpty ? null : measurementId,
            ),
          );
        } else {
          setupError = 'Firebase web configuration अभी जोड़ी नहीं गई है.';
          status = setupError!;
          return;
        }
      }

      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      const papaUid = String.fromEnvironment(
        'PAPA_UID',
        defaultValue: '0yh2oRY78kN1jhRpbFVlLfJbDHy2',
      );
      final signedInUser = _auth!.currentUser;
      if (signedInUser != null && signedInUser.uid != papaUid) {
        await _auth!.signOut();
      }
      _firestore!.settings = Settings(
        persistenceEnabled: true,
        webPersistentTabManager: kIsWeb
            ? const WebPersistentMultipleTabManager()
            : null,
      );

      if (!kIsWeb) {
        await GoogleSignIn.instance.initialize(
          serverClientId: webClientId.isEmpty ? null : webClientId,
        );
        googleInitialized = true;
      }
      configured = true;
      status = user == null ? 'Google से साइन इन करें' : 'Firestore चालू है';
    } catch (error) {
      final message = '$error';
      // Another tab may already own web persistence; persistence still works
      // there, while Firebase's auth and network operations remain usable.
      if (kIsWeb && message.toLowerCase().contains('failed-precondition')) {
        try {
          _auth ??= FirebaseAuth.instance;
          _firestore ??= FirebaseFirestore.instance;
          configured = true;
          status = user == null
              ? 'Google से साइन इन करें'
              : 'Firestore चालू है';
          return;
        } catch (_) {}
      }
      setupError = message;
      status = 'Firebase setup पूरा नहीं है';
    }
  }

  Future<UserCredential> signInWithGoogle() async {
    final auth = _auth;
    if (!configured || auth == null) {
      throw StateError('Firebase project configuration जोड़ें.');
    }
    try {
      late final UserCredential credential;
      if (kIsWeb) {
        credential = await auth.signInWithPopup(GoogleAuthProvider());
      } else {
        if (!googleInitialized) {
          await GoogleSignIn.instance.initialize();
          googleInitialized = true;
        }
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw StateError(
            'Google sign-in ने ID token नहीं दिया. OAuth setup जाँचें.',
          );
        }
        credential = await auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
      }

      const papaUid = String.fromEnvironment(
        'PAPA_UID',
        defaultValue: '0yh2oRY78kN1jhRpbFVlLfJbDHy2',
      );
      if (papaUid.isNotEmpty && credential.user?.uid != papaUid) {
        await auth.signOut();
        throw StateError('यह Google account Papa के लिए allow नहीं है.');
      }
      status = 'Firestore से जोड़ रहे हैं…';
      return credential;
    } catch (error) {
      status = 'Google sign-in नहीं हुआ';
      rethrow;
    }
  }

  Future<void> signOut() async {
    if (FirestoreLedgerStore.instance.pendingWritesCount > 0) {
      throw StateError('पहले बाकी sync पूरी होने दें.');
    }
    await _firestore?.waitForPendingWrites();
    if (googleInitialized) await GoogleSignIn.instance.signOut();
    await _auth?.signOut();
    await FirestoreLedgerStore.instance.stop();
    status = 'Google से साइन इन करें';
  }

  Future<void> waitForPendingWrites() async {
    await _firestore?.waitForPendingWrites();
  }
}
