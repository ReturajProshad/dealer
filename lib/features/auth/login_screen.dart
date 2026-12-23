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
  late final _phone = TextEditingController(text: ref.read(authProvider).phone);

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String? _validate(String? value) =>
      RegExp(r'^\+?\d{10,15}$').hasMatch(value ?? '')
      ? null
      : 'Enter a valid mobile number';

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ref.read(authProvider.notifier).sendOtp(_phone.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return AuthLayout(
      icon: Icons.storefront_outlined,
      title: 'Dealer login',
      subtitle: 'Enter your mobile number to receive a one-time code.',
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _phone,
            enabled: !auth.isLoading,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
              LengthLimitingTextInputFormatter(16),
            ],
            decoration: InputDecoration(
              labelText: 'Mobile number',
              prefixIcon: const Icon(Icons.phone_outlined),
              errorText: auth.error,
            ),
            validator: _validate,
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(height: 24),
        LoadingButton(
          label: 'Send OTP',
          isLoading: auth.isLoading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
