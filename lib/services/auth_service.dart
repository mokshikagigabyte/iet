import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../network/api_service.dart';

class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  // ============ EMAIL LOGIN ============
  static Future<UserCredential> emailLogin(String email, String pass) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: pass,
    );

    final res = await ApiService.syncUser(
      fullName: cred.user!.displayName,
      profileImage: cred.user!.photoURL,
    );

    if (!res.ok) {
      debugPrint("❌ Login DB Sync Error: ${res.error}");
      throw Exception('Database Sync Failed: ${res.error}');
    }

    return cred;
  }

  // ============ EMAIL REGISTER ============
  static Future<UserCredential> emailRegister(
      String email,
      String pass, {
        String? fullName,
        String? phoneNumber,
      }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: pass,
    );

    if (fullName != null && fullName.isNotEmpty) {
      await cred.user!.updateDisplayName(fullName);
    }

    final res = await ApiService.syncUser(
      fullName: fullName ?? cred.user!.displayName,
      phoneNumber: phoneNumber,
      profileImage: cred.user!.photoURL,
    );

    if (!res.ok) {
      debugPrint("❌ Register DB Sync Error: ${res.error}");
      throw Exception('Database Sync Failed: ${res.error}');
    }

    return cred;
  }

  // ============ GOOGLE LOGIN ============
  static Future<UserCredential?> googleLogin() async {
    try {
      final gUser = await GoogleSignIn.instance.authenticate();
      final idToken = gUser.authentication.idToken;
      final clientAuth = await gUser.authorizationClient.authorizeScopes(['email', 'profile']);
      final accessToken = clientAuth.accessToken;

      final credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );

      final cred = await _auth.signInWithCredential(credential);

      final res = await ApiService.syncUser(
        fullName: cred.user!.displayName,
        profileImage: cred.user!.photoURL,
      );

      if (!res.ok) {
        debugPrint("❌ Google DB Sync Error: ${res.error}");
        await _auth.signOut();
        throw Exception('Database Sync Failed: ${res.error}');
      }

      return cred;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    } catch (e) {
      debugPrint("❌ Google Login Error: $e");
      rethrow;
    }
  }

  // ============ SEND RESET LINK (For Google Users to set Password) ============
  static Future<void> sendSetPasswordEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ============ LOGOUT ============
  static Future<void> logout() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }

  // ============ FORGOT PASSWORD ============
  static Future<void> forgotPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ============ ERROR MESSAGES ============
  static String errorMessage(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found': return 'यह email registered नहीं है';
        case 'wrong-password': return 'Password गलत है';
        case 'invalid-credential': return 'ईमेल या पासवर्ड गलत है';
        case 'invalid-email': return 'Email format गलत है';
        case 'user-disabled': return 'यह account blocked है';
        case 'email-already-in-use': return 'Email पहले से registered है';
        case 'weak-password': return 'Password कम से कम 6 characters';
        case 'too-many-requests': return 'बहुत बार try किया, थोड़ी देर बाद';
        case 'network-request-failed': return 'Internet check करें';
        default: return e.message ?? e.code;
      }
    } else if (e is GoogleSignInException) {
      return 'Google Login Error: ${e.description ?? e.code.name}';
    }
    return e.toString().replaceAll('Exception: ', '');
  }
}