import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';
import 'auth_layout.dart';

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

  String? _validatePhone(String? value) =>
      RegExp(r'^\+?\d{10,15}$').hasMatch(value ?? '')
      ? null
      : 'Enter a valid mobile number';

  // String? _validatePassword(String? value) =>
  //     (value ?? '').isEmpty ? 'Enter your password' : null;

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ref
          .read(authProvider.notifier)
          .login(
            // username: _username.text.trim(),
            phone: _phone.text,
            // password: _password.text,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return AuthLayout(
      icon: Icons.format_paint_outlined,
      title: 'Dealer login',
      subtitle: 'Log in to receive a one-time code on your mobile.',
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
                TextFormField(
                  controller: _phone,
                  enabled: !auth.isLoading,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Mobile number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: _validatePhone,
                  onFieldSubmitted: (_) => _submit(),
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
      ],
    );
  }
}
