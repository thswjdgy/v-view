import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/auth/local_auth_service.dart';
import '../../data/local/hive_service.dart';
import '../../data/remote/auth/auth_service.dart';
import '../../demo/demo_mode.dart';
import '../../domain/auth/user_model.dart';

/// 로컬 모드는 이 PC 에만 저장하는 계정, 실제 모드는 Firebase 계정
final authServiceProvider = Provider<AuthService>(
    (_) => kDemoMode ? LocalAuthService() : FirebaseAuthService());

/// 로그인 상태 스트림 — 로그인/로그아웃·이름 변경을 실시간으로 받는다
final authStateProvider = StreamProvider<UserModel?>((ref) {
  return ref.read(authServiceProvider).authStateChanges;
});

/// 로그인한 계정의 기록 저장소. 예전 버전(계정 구분 없음)의 기록은
/// 실제 모드에서 처음 로그인한 계정이 이어받는다.
final accountStorageProvider =
    Provider((_) => const AccountStorage(claimLegacy: !kDemoMode));

enum AuthStatus { idle, loading, success, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.idle,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({AuthStatus? status, UserModel? user, String? errorMessage}) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        errorMessage: errorMessage,
      );
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authServiceProvider), ref.read(accountStorageProvider));
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _service;

  final AccountStorage _storage;

  AuthNotifier(this._service, this._storage) : super(const AuthState());

  Future<void> signIn(String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final user = await _service.signInWithEmail(email, password);
      state = state.copyWith(status: AuthStatus.success, user: user);
    } on Exception catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> signUp(String email, String password, String name) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final user = await _service.signUpWithEmail(email, password, name);
      state = state.copyWith(status: AuthStatus.success, user: user);
    } on Exception catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> signOut() async {
    await _service.signOut();
    state = const AuthState();
  }

  /// 이름 바꾸기. 실패하면 사용자용 문구를 담은 Exception 을 던진다.
  Future<void> updateName(String name) => _service.updateName(name);

  /// 회원 탈퇴 — 비밀번호 확인 후 계정과 이 기기의 기록을 지운다.
  /// 실패하면 사용자용 문구를 담은 Exception 을 던진다.
  Future<void> deleteAccount(String uid, String password) async {
    await _service.deleteAccount(password);
    await _storage.delete(uid);
    state = const AuthState();
  }

  /// 비밀번호 재설정 메일. 실패하면 사용자용 문구를 담은 Exception 을 던진다.
  Future<void> sendPasswordReset(String email) => _service.sendPasswordReset(email);

  /// 화면을 옮길 때 이전 화면의 오류 문구가 남지 않게 한다.
  void clearError() {
    if (state.errorMessage != null || state.status == AuthStatus.error) {
      state = const AuthState();
    }
  }
}
