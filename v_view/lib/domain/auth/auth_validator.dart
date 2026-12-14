/// 로그인·회원가입 입력 검증. 문제가 없으면 null, 있으면 사용자에게 보여줄 문구.
/// 서버(Firebase)에 보내기 전에 걸러서 알 수 없는 오류 코드가 뜨지 않게 한다.
abstract final class AuthValidator {
  static const minPasswordLength = 6;

  static bool _looksLikeEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  static String? login(String email, String password) {
    if (email.trim().isEmpty) return '이메일을 입력해 주세요.';
    if (!_looksLikeEmail(email.trim())) return '올바른 이메일 주소를 입력해 주세요.';
    if (password.isEmpty) return '비밀번호를 입력해 주세요.';
    return null;
  }

  static String? signup({
    required String name,
    required String email,
    required String password,
    required String passwordConfirm,
  }) {
    if (name.trim().isEmpty) return '이름을 입력해 주세요.';
    if (!_looksLikeEmail(email.trim())) return '올바른 이메일 주소를 입력해 주세요.';
    if (password.length < minPasswordLength) return '비밀번호는 6자 이상이어야 해요.';
    if (password != passwordConfirm) return '비밀번호가 일치하지 않아요.';
    return null;
  }
}
