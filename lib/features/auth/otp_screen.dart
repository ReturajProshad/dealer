import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';
import 'auth_layout.dart';
import 'auth_repository.dart';
import 'otp_input.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _verify(String code) => ref.read(authProvider.notifier).verifyOtp(code);

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final controller = ref.read(authProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final isDemo = ref.watch(authRepositoryProvider) is FakeAuthRepository;

    // Start over after a rejected code.
    ref.listen(authProvider.select((s) => s.error), (_, error) {
      if (error != null) _code.clear();
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.changeNumber();
      },
      child: AuthLayout(
        icon: Icons.sms_outlined,
        title: 'Verify your number',
        subtitle: 'Enter the $otpLength-digit code sent to ${auth.phone}',
        onBack: auth.isLoading ? null : controller.changeNumber,
        children: [
          OtpInput(
            controller: _code,
            length: otpLength,
            hasError: auth.error != null,
            readOnly: auth.isLoading,
            onCompleted: _verify,
          ),
          if (auth.error case final error?) ...[
            const SizedBox(height: 12),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.error),
            ),
          ],
          if (isDemo) ...[
            const SizedBox(height: 12),
            const Text(
              'Demo mode: use ${FakeAuthRepository.demoCode}',
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 24),
          ListenableBuilder(
            listenable: _code,
            builder: (context, _) => LoadingButton(
              label: 'Verify',
              isLoading: auth.isLoading,
              onPressed: _code.text.length == otpLength
                  ? () => _verify(_code.text)
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: auth.resendIn > 0 || auth.isLoading
                ? null
                : () {
                    _code.clear();
                    controller.resendOtp();
                  },
            child: Text(
              auth.resendIn > 0
                  ? 'Resend code in ${auth.resendIn}s'
                  : 'Resend code',
            ),
          ),
        ],
      ),
    );
  }
}
