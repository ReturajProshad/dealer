import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Mobile number input shared by the login and registration forms.
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    required this.enabled,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  static String? _validate(String? value) =>
      RegExp(r'^\+?\d{10,15}$').hasMatch(value ?? '')
      ? null
      : 'Enter a valid mobile number';

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.telephoneNumber],
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
        LengthLimitingTextInputFormatter(16),
      ],
      decoration: const InputDecoration(
        labelText: 'Mobile number',
        prefixIcon: Icon(Icons.phone_outlined),
      ),
      validator: _validate,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
    );
  }
}
