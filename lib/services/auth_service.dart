import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _verificationId;
  int? _resendToken;

  User? get currentUser => _auth.currentUser;
  String? get verificationId => _verificationId;

  // Send OTP to phone number
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String) onCodeSent,
    required Function(String) onError,
    required Function(PhoneAuthCredential) onAutoVerify,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),

        // Auto-retrieve verification code on Android
        verificationCompleted: (PhoneAuthCredential credential) async {
          onAutoVerify(credential);
        },

        // Called when verification fails
        verificationFailed: (FirebaseAuthException e) {
          if (e.code == 'invalid-phone-number') {
            onError('The phone number is invalid.');
          } else if (e.code == 'too-many-requests') {
            onError('Too many requests. Please try again later.');
          } else {
            onError('Verification failed: ${e.message}');
          }
        },

        // Called when code is sent
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          onCodeSent(verificationId);
        },

        // Called when timeout occurs
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },

        forceResendingToken: _resendToken,
      );
    } catch (e) {
      onError('Error: ${e.toString()}');
    }
  }

  // Verify OTP code
  Future<UserCredential?> verifyOTP({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      notifyListeners();
      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code') {
        throw 'Invalid verification code';
      } else if (e.code == 'session-expired') {
        throw 'Verification code has expired. Please resend the code.';
      } else {
        throw 'Verification failed: ${e.message}';
      }
    } catch (e) {
      throw 'Error: ${e.toString()}';
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
    _verificationId = null;
    _resendToken = null;
    notifyListeners();
  }
}
