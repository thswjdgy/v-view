import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../../../domain/auth/user_model.dart';
import '../../remote/auth/auth_service.dart';
import '../hive_service.dart';

/// 로컬 모드 계정 — 서버 없이 이 PC 브라우저(Hive)에만 저장한다.
/// 비밀번호는 원문 대신 무작위 솔트를 붙인 SHA-256 해시만 남긴다.
class LocalAuthService implements AuthService {
  static const _keySession = 'local_session_uid';

  /// 체험 계정 — 예시 연습 기록이 들어 있다 (로그인 화면에서 한 번에 들어갈 수 있다)
  static const sampleUid = 'local_sample';
  static const sampleEmail = 'demo@v-view.app';
  static const samplePassword = 'vview1234';
  static const sampleName = '체험 사용자';

  final _changes = StreamController<UserModel?>.broadcast();

  @override
  Stream<UserModel?> get authStateChanges async* {
    yield _current();
    yield* _changes.stream;
  }

  static String _id(String email) => email.trim().toLowerCase();

  UserModel? _current() {
    final uid = HiveService.settingsBox.get(_keySession) as String?;
    if (uid == null) return null;
    for (final raw in HiveService.accountsBox.values) {
      if (raw['uid'] == uid) return _toModel(raw);
    }
    return null;
  }

  static UserModel _toModel(Map raw) => UserModel(
        uid: raw['uid'] as String,
        email: raw['email'] as String,
        name: raw['name'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(raw['createdAt'] as int),
      );

  static String _hash(String salt, String password) {
    List<int> digest = utf8.encode('$salt:$password');
    for (var i = 0; i < 1000; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64Url.encode(digest);
  }

  static String _randomHex(int bytes) {
    final r = Random.secure();
    return List.generate(bytes, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  static Map<String, Object> _newAccount(String uid, String email, String password, String name,
      [DateTime? createdAt]) {
    final salt = _randomHex(16);
    return {
      'uid': uid,
      'email': email.trim(),
      'name': name.trim(),
      'salt': salt,
      'hash': _hash(salt, password),
      'createdAt': (createdAt ?? DateTime.now()).millisecondsSinceEpoch,
    };
  }

  /// 체험 계정이 없으면 만든다. uid 를 돌려준다.
  static String ensureSampleAccount() {
    final id = _id(sampleEmail);
    if (!HiveService.accountsBox.containsKey(id)) {
      HiveService.accountsBox.put(
        id,
        _newAccount(sampleUid, sampleEmail, samplePassword, sampleName,
            DateTime.now().subtract(const Duration(days: 4))),
      );
    }
    return sampleUid;
  }

  void _setSession(String? uid) {
    if (uid == null) {
      HiveService.settingsBox.delete(_keySession);
    } else {
      HiveService.settingsBox.put(_keySession, uid);
    }
    _changes.add(_current());
  }

  Map _accountOf(String uid) =>
      HiveService.accountsBox.values.firstWhere((raw) => raw['uid'] == uid);

  String _requireSession() {
    final uid = HiveService.settingsBox.get(_keySession) as String?;
    if (uid == null) throw Exception('로그인이 필요해요.');
    return uid;
  }

  @override
  Future<UserModel> signInWithEmail(String email, String password) async {
    final raw = HiveService.accountsBox.get(_id(email));
    if (raw == null || _hash(raw['salt'] as String, password) != raw['hash']) {
      throw Exception('이메일 또는 비밀번호가 올바르지 않습니다.');
    }
    _setSession(raw['uid'] as String);
    return _toModel(raw);
  }

  @override
  Future<UserModel> signUpWithEmail(String email, String password, String name) async {
    final id = _id(email);
    if (HiveService.accountsBox.containsKey(id)) {
      throw Exception('이미 가입된 이메일이에요. 로그인해 주세요.');
    }
    final raw = _newAccount('local_${_randomHex(8)}', email, password, name);
    await HiveService.accountsBox.put(id, raw);
    _setSession(raw['uid'] as String);
    return _toModel(raw);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    throw Exception('이 PC 계정은 메일로 비밀번호를 찾을 수 없어요. 새로 가입하거나 체험 계정을 써 주세요.');
  }

  @override
  Future<void> updateName(String name) async {
    final raw = Map.of(_accountOf(_requireSession()));
    raw['name'] = name.trim();
    await HiveService.accountsBox.put(_id(raw['email'] as String), raw);
    _changes.add(_current());
  }

  @override
  Future<void> deleteAccount(String password) async {
    final raw = _accountOf(_requireSession());
    if (_hash(raw['salt'] as String, password) != raw['hash']) {
      throw Exception('비밀번호가 올바르지 않습니다.');
    }
    await HiveService.accountsBox.delete(_id(raw['email'] as String));
    _setSession(null);
  }

  @override
  Future<void> signOut() async => _setSession(null);
}
