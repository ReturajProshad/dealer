import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';
import 'auth_layout.dart';
import 'phone_field.dart';

/// Creates a dealer account. The mobile number typed on the login screen is
/// filled in already.
class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: ref.read(authProvider).phone);
  final _name = TextEditingController();
  final _shopName = TextEditingController();
  final _address = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    _shopName.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ref
          .read(authProvider.notifier)
          .register(
            phone: _phone.text,
            name: _name.text.trim(),
            shopName: _shopName.text.trim(),
            address: _address.text.trim(),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final controller = ref.read(authProvider.notifier);

    Widget field({
      required TextEditingController controller,
      required String label,
      required IconData icon,
      required String emptyMessage,
      required String autofillHint,
      bool isLast = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !auth.isLoading,
        textCapitalization: TextCapitalization.words,
        textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
        autofillHints: [autofillHint],
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: (value) =>
            (value ?? '').trim().isEmpty ? emptyMessage : null,
        onFieldSubmitted: isLast ? (_) => _submit() : null,
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.backToLogin();
      },
      child: AuthLayout(
        icon: Icons.person_add_alt_1_outlined,
        title: 'Register as a dealer',
        subtitle: 'Fill in your details to create an account.',
        onBack: auth.isLoading ? null : controller.backToLogin,
        children: [
          Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                children: [
                  PhoneField(
                    controller: _phone,
                    enabled: !auth.isLoading,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),
                  field(
                    controller: _name,
                    label: 'Your name',
                    icon: Icons.person_outline,
                    emptyMessage: 'Enter your name',
                    autofillHint: AutofillHints.name,
                  ),
                  field(
                    controller: _shopName,
                    label: 'Shop name',
                    icon: Icons.storefront_outlined,
                    emptyMessage: 'Enter your shop name',
                    autofillHint: AutofillHints.organizationName,
                  ),
                  field(
                    controller: _address,
                    label: 'Shop address',
                    icon: Icons.location_on_outlined,
                    emptyMessage: 'Enter your shop address',
                    autofillHint: AutofillHints.fullStreetAddress,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),
          if (auth.error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          LoadingButton(
            label: 'Register and send OTP',
            isLoading: auth.isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
