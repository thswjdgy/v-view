import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../../../domain/auth/user_model.dart';
import 'firebase_service.dart';

/// 로그인·회원가입 — 실제 모드는 Firebase([FirebaseAuthService]),
/// 로컬 모드는 이 PC 브라우저에만 저장하는 계정([LocalAuthService])을 쓴다.
/// 실패하면 사용자에게 보여줄 문구를 담은 Exception 을 던진다.
abstract class AuthService {
  /// 로그인/로그아웃과 이름 변경을 알린다. 로그아웃 상태면 null.
  Stream<UserModel?> get authStateChanges;

  Future<UserModel> signInWithEmail(String email, String password);
  Future<UserModel> signUpWithEmail(String email, String password, String name);
  Future<void> sendPasswordReset(String email);
  Future<void> updateName(String name);

  /// 비밀번호를 한 번 더 확인하고 계정을 지운다 (회원 탈퇴).
  Future<void> deleteAccount(String password);

  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  CollectionReference get _users => _firestore.collection('users');

  /// Firestore 프로필은 부가 정보라 오래 기다리지 않는다 (오프라인·규칙 거부 시 멈춤 방지)
  static const _profileTimeout = Duration(seconds: 4);

  static UserModel? _toModel(User? u) => u == null
      ? null
      : UserModel(
          uid: u.uid,
          email: u.email ?? '',
          name: u.displayName ?? '',
          createdAt: u.metadata.creationTime ?? DateTime.now(),
        );

  /// 로그인/로그아웃뿐 아니라 이름(displayName) 변경도 알린다.
  @override
  Stream<UserModel?> get authStateChanges => _auth.userChanges().map(_toModel);

  @override
  Future<UserModel> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      // Firestore 읽기 실패(보안 규칙·오프라인 등)해도 로그인 성공으로 처리
      try {
        final doc = await _users.doc(uid).get().timeout(_profileTimeout);
        if (doc.exists) return UserModel.fromFirestore(doc);
      } catch (e) {
        debugPrint('[auth] 프로필 읽기 건너뜀: $e');
      }
      return _toModel(cred.user)!;
    } catch (e) {
      throw Exception(FirebaseService.handleFirebaseError(e));
    }
  }

  @override
  Future<UserModel> signUpWithEmail(String email, String password, String name) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = UserModel(
        uid: cred.user!.uid,
        email: email.trim(),
        name: name.trim(),
        createdAt: DateTime.now(),
      );
      // 계정은 이미 만들어졌다 — 이후 단계가 실패해도 가입 실패로 처리하지 않는다.
      // (실패로 보이면 재시도 시 "이미 사용 중인 이메일"이 떠서 가입이 막힌 것처럼 보인다)
      try {
        await cred.user!.updateDisplayName(name.trim());
        await cred.user!.reload();
      } catch (e) {
        debugPrint('[auth] 이름 저장 건너뜀: $e');
      }
      unawaited(_saveProfile(user));
      return user;
    } catch (e) {
      throw Exception(FirebaseService.handleFirebaseError(e));
    }
  }

  /// Firestore 에 프로필 저장 (부가 기능 — 보안 규칙에 막혀도 가입은 성공)
  Future<void> _saveProfile(UserModel user) async {
    try {
      await _users.doc(user.uid).set(user.toMap()).timeout(_profileTimeout);
    } catch (e) {
      debugPrint('[auth] 프로필 저장 건너뜀: $e');
    }
  }

  /// 비밀번호 재설정 메일 발송 (InterviewAI 앱의 비밀번호 찾기를 옮김)
  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.setLanguageCode('ko');
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw Exception(FirebaseService.handleFirebaseError(e));
    }
  }

  @override
  Future<void> updateName(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('로그인이 필요해요.');
    try {
      await user.updateDisplayName(name.trim());
      await user.reload(); // userChanges 로 새 이름이 퍼진다
    } catch (e) {
      throw Exception(FirebaseService.handleFirebaseError(e));
    }
    try {
      await _users.doc(user.uid).update({'name': name.trim()}).timeout(_profileTimeout);
    } catch (e) {
      debugPrint('[auth] 프로필 이름 저장 건너뜀: $e');
    }
  }

  @override
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) throw Exception('로그인이 필요해요.');
    try {
      // 탈퇴는 최근 로그인이 필요해서 비밀번호로 다시 확인한다
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
      try {
        await _users.doc(user.uid).delete().timeout(_profileTimeout);
      } catch (e) {
        debugPrint('[auth] 프로필 삭제 건너뜀: $e');
      }
      await user.delete();
    } catch (e) {
      throw Exception(FirebaseService.handleFirebaseError(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception(FirebaseService.handleFirebaseError(e));
    }
  }
}
