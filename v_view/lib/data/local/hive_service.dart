import 'package:hive_flutter/hive_flutter.dart';

const _boxSession = 'sessions';
const _boxReport = 'reports';
const _boxHistory = 'history';
const _boxSessionInput = 'session_input';
const _boxSettings = 'settings';
const _boxAccounts = 'accounts';

/// 계정마다 따로 두는 상자 (연습 기록·리포트·진행 중 면접·입력값)
const _perAccount = [_boxSession, _boxReport, _boxHistory, _boxSessionInput];

/// 예전 버전(계정 구분 없이 저장)의 기록을 이어받은 계정
const _keyLegacyOwner = 'legacy_owner';

class HiveService {
  static Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      for (final name in _perAccount) Hive.openBox<Map>(name),
      Hive.openBox(_boxSettings),
      Hive.openBox<Map>(_boxAccounts),
    ]);
  }

  /// 지금 로그인한 계정 (null 이면 계정 구분 없는 기본 상자 — 테스트·로그인 전)
  static String? _account;

  static String _name(String base) => _account == null ? base : '${base}_$_account';

  /// Hive 상자 이름은 소문자·밑줄만 안전하다
  static String _key(String uid) => uid.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');

  /// 이 계정의 상자를 열고 이후 읽기·쓰기를 이 계정 것으로 바꾼다.
  /// [claimLegacy] 면 예전 버전에서 계정 구분 없이 쌓인 기록을 처음 로그인한 계정이 이어받는다.
  static Future<void> useAccount(String uid, {bool claimLegacy = false}) async {
    final key = _key(uid);
    await Future.wait([for (final name in _perAccount) Hive.openBox<Map>('${name}_$key')]);
    _account = key;
    if (claimLegacy) _claimLegacy(key);
  }

  static void _claimLegacy(String key) {
    if (settingsBox.get(_keyLegacyOwner) != null) return;
    final legacy = Hive.box<Map>(_boxHistory);
    if (legacy.isEmpty || historyBox.isNotEmpty) return;
    for (final name in _perAccount) {
      final from = Hive.box<Map>(name);
      Hive.box<Map>('${name}_$key').putAll(Map.of(from.toMap()));
    }
    settingsBox.put(_keyLegacyOwner, key);
  }

  /// 회원 탈퇴 — 이 계정의 기록을 기기에서 지운다.
  static Future<void> deleteAccountData(String uid) async {
    final key = _key(uid);
    if (_account == key) _account = null;
    await Future.wait([for (final name in _perAccount) Hive.deleteBoxFromDisk('${name}_$key')]);
  }

  static Box<Map> get sessionBox => Hive.box<Map>(_name(_boxSession));
  static Box<Map> get reportBox => Hive.box<Map>(_name(_boxReport));
  static Box<Map> get historyBox => Hive.box<Map>(_name(_boxHistory));
  static Box<Map> get sessionInputBox => Hive.box<Map>(_name(_boxSessionInput));

  /// 기기 공통 설정 (온보딩 노출, 질문 읽어주기 등)
  static Box get settingsBox => Hive.box(_boxSettings);

  /// 로컬 모드 계정 목록 (이 PC 브라우저에만 저장)
  static Box<Map> get accountsBox => Hive.box<Map>(_boxAccounts);
}

/// 로그인한 계정의 저장소로 바꿔 주는 창구 — 테스트에서 디스크 없이 대체할 수 있게 분리했다.
class AccountStorage {
  final bool claimLegacy;
  const AccountStorage({this.claimLegacy = false});

  Future<void> use(String uid) => HiveService.useAccount(uid, claimLegacy: claimLegacy);
  Future<void> delete(String uid) => HiveService.deleteAccountData(uid);
}
