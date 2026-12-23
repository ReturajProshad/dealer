import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';

const otpLength = 6;
const resendDelaySeconds = 30;

enum AuthStep { phone, otp, signedIn }

class AuthState {
  const AuthState({
    this.step = AuthStep.phone,
    this.phone = '',
    this.isLoading = false,
    this.error,
    this.resendIn = 0,
  });

  final AuthStep step;
  final String phone;
  final bool isLoading;
  final String? error;

  /// Seconds until another code can be requested.
  final int resendIn;

  /// [error] is cleared unless [keepError] is set or a new one is given.
  AuthState copyWith({
    AuthStep? step,
    String? phone,
    bool? isLoading,
    String? error,
    bool keepError = false,
    int? resendIn,
  }) => AuthState(
    step: step ?? this.step,
    phone: phone ?? this.phone,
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

  Future<void> sendOtp(String phone) => _run(() async {
    await ref.read(authRepositoryProvider).sendOtp(phone);
    if (!ref.mounted) return;
    state = state.copyWith(step: AuthStep.otp, phone: phone);
    _startResendTimer();
  });

  Future<void> resendOtp() async {
    if (state.resendIn > 0) return;
    await sendOtp(state.phone);
  }

  Future<void> verifyOtp(String code) => _run(() async {
    await ref.read(authRepositoryProvider).verifyOtp(state.phone, code);
    if (!ref.mounted) return;
    _timer?.cancel();
    state = state.copyWith(step: AuthStep.signedIn);
  });

  void changeNumber() {
    if (state.isLoading) return;
    _timer?.cancel();
    state = AuthState(phone: state.phone);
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
