import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A failure whose [message] can be shown to the user.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

abstract interface class AuthRepository {
  /// Checks the credentials and sends a code to [phone].
  ///
  /// Throws [AuthException] when the credentials are rejected.
  Future<void> login({
    required String username,
    required String phone,
    required String password,
  });

  Future<void> resendOtp(String phone);

  /// Throws [AuthException] when the code is wrong or expired.
  Future<void> verifyOtp(String phone, String code);
}

/// Stand-in until there is a backend. It accepts any credentials, sends no
/// SMS and only checks for [demoCode], so it must be replaced before release.
class FakeAuthRepository implements AuthRepository {
  static const demoCode = '123456';

  @override
  Future<void> login({
    required String username,
    required String phone,
    required String password,
  }) => Future.delayed(const Duration(milliseconds: 800));

  @override
  Future<void> resendOtp(String phone) =>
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
