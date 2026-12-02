import 'dart:async' show TimeoutException;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class FirebaseService {
  FirebaseService._();

  static String handleFirebaseError(Object e) {
    // 원인 파악용 (개인정보 없이 코드·메시지만)
    debugPrint('[auth] ${e.runtimeType}: ${e is FirebaseException ? e.code : e}');
    if (e is FirebaseAuthException) {
      return _translateAuthError(e.code);
    }
    if (e is FirebaseException) {
      return switch (e.code) {
        'unavailable' || 'network-request-failed' => '네트워크 연결을 확인해주세요.',
        _ => '오류가 발생했습니다. 잠시 후 다시 시도해주세요. (${e.code})',
      };
    }
    if (e is TimeoutException) {
      return '서버 응답이 늦어요. 네트워크를 확인하고 다시 시도해주세요.';
    }
    return '오류가 발생했습니다. 잠시 후 다시 시도해주세요.';
  }

  static String _translateAuthError(String code) {
    return switch (code) {
      'user-not-found' => '등록되지 않은 이메일입니다.',
      'wrong-password' => '비밀번호가 올바르지 않습니다.',
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'INVALID_LOGIN_CREDENTIALS' => '이메일 또는 비밀번호가 올바르지 않습니다.',
      'user-disabled' => '비활성화된 계정입니다.',
      'too-many-requests' => '로그인 시도가 너무 많습니다. 잠시 후 다시 시도해주세요.',
      'email-already-in-use' => '이미 사용 중인 이메일입니다.',
      'weak-password' => '비밀번호는 6자 이상이어야 합니다.',
      'invalid-email' => '올바른 이메일 형식이 아닙니다.',
      'network-request-failed' => '네트워크 연결을 확인해주세요.',
      'requires-recent-login' => '보안을 위해 다시 로그인해주세요.',
      // Android 에서 빈 값이 넘어가면 나는 코드
      'channel-error' => '이메일과 비밀번호를 모두 입력해 주세요.',
      'missing-password' => '비밀번호를 입력해 주세요.',
      'missing-email' => '이메일을 입력해 주세요.',
      'operation-not-allowed' => '이메일 로그인이 비활성화되어 있어요. 관리자에게 문의해 주세요.',
      'internal-error' => '일시적인 오류예요. 잠시 후 다시 시도해주세요.',
      _ => '오류가 발생했습니다. ($code)',
    };
  }
}
