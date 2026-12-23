import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';

const otpLength = 6;
const resendDelaySeconds = 30;

enum AuthStep { login, register, otp, signedIn }

class AuthState {
  const AuthState({
    this.step = AuthStep.login,
    this.username = '',
    this.phone = '',
    this.dealerName = '',
    this.isLoading = false,
    this.error,
    this.resendIn = 0,
  });

  final AuthStep step;
  final String username;
  final String phone;

  /// The shop name, known once signed in.
  final String dealerName;
  final bool isLoading;
  final String? error;

  /// Seconds until another code can be requested.
  final int resendIn;

  /// [error] is cleared unless [keepError] is set or a new one is given.
  AuthState copyWith({
    AuthStep? step,
    String? username,
    String? phone,
    String? dealerName,
    bool? isLoading,
    String? error,
    bool keepError = false,
    int? resendIn,
  }) => AuthState(
    step: step ?? this.step,
    username: username ?? this.username,
    phone: phone ?? this.phone,
    dealerName: dealerName ?? this.dealerName,
    isLoading: isLoading ?? this.isLoading,
    error: error ?? (keepError ? this.error : null),
    resendIn: resendIn ?? this.resendIn,
  );
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  Timer? _timer;

  @override
  AuthState build() {
    ref.onDispose(() => _timer?.cancel());
    return const AuthState();
  }

  /// Returns false when [phone] has no account. Other failures are reported in
  /// [AuthState.error].
  ///
  /// The password is only passed on, never kept in [AuthState].
  Future<bool> login({
    required String phone,
    // Optional while these fields are commented out on the login screen.
    String username = '',
    String password = '',
  }) async {
    var isRegistered = true;
    await _run(() async {
      try {
        await ref
            .read(authRepositoryProvider)
            .login(username: username, phone: phone, password: password);
      } on NotRegisteredException {
        isRegistered = false;
        return;
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        step: AuthStep.otp,
        username: username,
        phone: phone,
      );
      _startResendTimer();
    });
    return isRegistered;
  }

  /// Opens the registration screen with [phone] filled in.
  void startRegistration(String phone) {
    if (state.isLoading) return;
    state = AuthState(step: AuthStep.register, phone: phone);
  }

  Future<void> register({
    required String phone,
    required String name,
    required String shopName,
    required String address,
  }) => _run(() async {
    await ref
        .read(authRepositoryProvider)
        .register(
          phone: phone,
          name: name,
          shopName: shopName,
          address: address,
        );
    if (!ref.mounted) return;
    state = state.copyWith(step: AuthStep.otp, phone: phone);
    _startResendTimer();
  });

  Future<void> resendOtp() async {
    if (state.resendIn > 0) return;
    await _run(() async {
      await ref.read(authRepositoryProvider).resendOtp(state.phone);
      if (!ref.mounted) return;
      _startResendTimer();
    });
  }

  Future<void> verifyOtp(String code) => _run(() async {
    final dealerName = await ref
        .read(authRepositoryProvider)
        .verifyOtp(state.phone, code);
    if (!ref.mounted) return;
    _timer?.cancel();
    state = state.copyWith(step: AuthStep.signedIn, dealerName: dealerName);
  });

  void backToLogin() {
    if (state.isLoading) return;
    _timer?.cancel();
    state = AuthState(username: state.username, phone: state.phone);
  }

  void signOut() {
    _timer?.cancel();
    state = const AuthState();
  }

  /// Runs one request at a time, tracking loading and errors.
  Future<void> _run(Future<void> Function() action) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true);
    String? error;
    try {
      await action();
    } on AuthException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: false, error: error);
  }

  void _startResendTimer() {
    _timer?.cancel();
    state = state.copyWith(resendIn: resendDelaySeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      state = state.copyWith(resendIn: state.resendIn - 1, keepError: true);
      if (state.resendIn <= 0) timer.cancel();
    });
  }
}
