import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A failure whose [message] can be shown to the user.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

/// Thrown by [AuthRepository.login] when the number has no account.
class NotRegisteredException implements Exception {
  const NotRegisteredException();
}

abstract interface class AuthRepository {
  /// Checks the credentials and sends a code to [phone].
  ///
  /// Throws [NotRegisteredException] when [phone] has no account, and
  /// [AuthException] when the credentials are rejected.
  Future<void> login({
    required String username,
    required String phone,
    required String password,
  });

  /// Creates a dealer account and sends a code to [phone].
  ///
  /// Throws [AuthException] when [phone] already has an account.
  Future<void> register({
    required String phone,
    required String name,
    required String shopName,
    required String address,
  });

  Future<void> resendOtp(String phone);

  /// Returns the dealer's shop name.
  ///
  /// Throws [AuthException] when the code is wrong or expired.
  Future<String> verifyOtp(String phone, String code);
}

/// Stand-in until there is a backend. Only [demoDealer] is registered, plus
/// anyone who registers until the app restarts. It sends no SMS and accepts
/// [demoCode] for every number, so it must be replaced before release.
class FakeAuthRepository implements AuthRepository {
  static const demoCode = '123456';
  static const demoDealer = '01700000001';

  /// Maps registered numbers to shop names.
  final _dealers = {demoDealer: 'Rahman Paint and Hardware House'};

  static bool isDemoDealer(String phone) => _local(phone) == demoDealer;

  /// Treats +8801..., 8801... and 01... as the same number.
  static String _local(String phone) =>
      phone.replaceFirst(RegExp(r'^\+?88(?=0)'), '');

  @override
  Future<void> login({
    required String username,
    required String phone,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!_dealers.containsKey(_local(phone))) {
      throw const NotRegisteredException();
    }
  }

  @override
  Future<void> register({
    required String phone,
    required String name,
    required String shopName,
    required String address,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (_dealers.containsKey(_local(phone))) {
      throw const AuthException(
        'This number is already registered. Go back and log in.',
      );
    }
    _dealers[_local(phone)] = shopName;
  }

  @override
  Future<void> resendOtp(String phone) =>
      Future.delayed(const Duration(milliseconds: 800));

  @override
  Future<String> verifyOtp(String phone, String code) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (code != demoCode) {
      throw const AuthException('Incorrect code. Please try again.');
    }
    return _dealers[_local(phone)]!;
  }
}

/// Return your real implementation here to connect a backend.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);
