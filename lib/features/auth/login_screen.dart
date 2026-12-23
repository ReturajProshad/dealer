import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';
import 'auth_layout.dart';
import 'auth_repository.dart';
import 'phone_field.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  // late final TextEditingController _username;
  late final TextEditingController _phone;
  // final _password = TextEditingController();
  // bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    // _username = TextEditingController(text: auth.username);
    _phone = TextEditingController(text: auth.phone);
  }

  @override
  void dispose() {
    // _username.dispose();
    _phone.dispose();
    // _password.dispose();
    super.dispose();
  }

  // String? _validateUsername(String? value) =>
  //     (value ?? '').trim().isEmpty ? 'Enter your username' : null;

  // String? _validatePassword(String? value) =>
  //     (value ?? '').isEmpty ? 'Enter your password' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Hide the keyboard so the message and register button are visible.
    FocusManager.instance.primaryFocus?.unfocus();
    final isRegistered = await ref
        .read(authProvider.notifier)
        .login(
          // username: _username.text.trim(),
          phone: _phone.text,
          // password: _password.text,
        );
    if (isRegistered || !mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('This number is not registered.'),
        ),
      );
  }

  void _register() {
    ScaffoldMessenger.of(context).clearSnackBars();
    ref.read(authProvider.notifier).startRegistration(_phone.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return AuthLayout(
      icon: Icons.format_paint_outlined,
      title: 'Dealer login',
      subtitle: 'Log in to receive a one-time code on your mobile.',
      top: const _AppName(),
      bottom: TextButton(
        onPressed: auth.isLoading ? null : _register,
        child: const Text('Not registered? Register here'),
      ),
      children: [
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              children: [
                // TextFormField(
                //   controller: _username,
                //   enabled: !auth.isLoading,
                //   textInputAction: TextInputAction.next,
                //   autocorrect: false,
                //   autofillHints: const [AutofillHints.username],
                //   decoration: const InputDecoration(
                //     labelText: 'Username',
                //     prefixIcon: Icon(Icons.person_outline),
                //   ),
                //   validator: _validateUsername,
                // ),
                // const SizedBox(height: 16),
                PhoneField(
                  controller: _phone,
                  enabled: !auth.isLoading,
                  onSubmitted: _submit,
                ),
                // const SizedBox(height: 16),
                // TextFormField(
                //   controller: _password,
                //   enabled: !auth.isLoading,
                //   obscureText: _hidePassword,
                //   textInputAction: TextInputAction.done,
                //   autofillHints: const [AutofillHints.password],
                //   decoration: InputDecoration(
                //     labelText: 'Password',
                //     prefixIcon: const Icon(Icons.lock_outline),
                //     suffixIcon: IconButton(
                //       tooltip: _hidePassword
                //           ? 'Show password'
                //           : 'Hide password',
                //       icon: Icon(
                //         _hidePassword
                //             ? Icons.visibility_outlined
                //             : Icons.visibility_off_outlined,
                //       ),
                //       onPressed: () =>
                //           setState(() => _hidePassword = !_hidePassword),
                //     ),
                //   ),
                //   validator: _validatePassword,
                //   onFieldSubmitted: (_) => _submit(),
                // ),
              ],
            ),
          ),
        ),
        if (auth.error case final error?) ...[
          const SizedBox(height: 12),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 24),
        LoadingButton(
          label: 'Log in',
          isLoading: auth.isLoading,
          onPressed: _submit,
        ),
        if (ref.watch(authRepositoryProvider) is FakeAuthRepository) ...[
          const SizedBox(height: 16),
          const Text(
            'Demo mode: registered dealer is ${FakeAuthRepository.demoDealer}',
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class _AppName extends StatelessWidget {
  const _AppName();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        children: [
          Text(
            'Nerolac',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            'by Returaj Proshad Shornocar',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
