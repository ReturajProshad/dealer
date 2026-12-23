import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A failure whose [message] can be shown to the user.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

abstract interface class AuthRepository {
  Future<void> sendOtp(String phone);

  /// Throws [AuthException] when the code is wrong or expired.
  Future<void> verifyOtp(String phone, String code);
}

/// Stand-in until there is a backend. It sends no SMS and accepts [demoCode]
/// for every number, so it must be replaced before release.
class FakeAuthRepository implements AuthRepository {
  static const demoCode = '123456';

  @override
  Future<void> sendOtp(String phone) =>
      Future.delayed(const Duration(milliseconds: 800));

  @override
  Future<void> verifyOtp(String phone, String code) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (code != demoCode) {
      throw const AuthException('Incorrect code. Please try again.');
    }
  }
}

/// Return your real implementation here to connect a backend.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);
