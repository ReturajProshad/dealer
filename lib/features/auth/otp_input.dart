import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One digit per box, backed by a single invisible text field so that paste,
/// backspace and SMS autofill behave normally.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    required this.length,
    required this.onCompleted,
    this.hasError = false,
    this.readOnly = false,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String> onCompleted;
  final bool hasError;
  final bool readOnly;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focus]),
              builder: (context, _) => Row(
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _box(context, i)),
                  ],
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: Semantics(
                label: 'One-time code',
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: true,
                  readOnly: widget.readOnly,
                  showCursor: false,
                  expands: true,
                  maxLines: null,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  onChanged: (code) {
                    if (code.length == widget.length) widget.onCompleted(code);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(BuildContext context, int index) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = widget.controller.text;
    final active =
        _focus.hasFocus && index == text.length.clamp(0, widget.length - 1);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          width: active ? 2 : 1,
          color: widget.hasError
              ? colors.error
              : active
              ? colors.primary
              : colors.outlineVariant,
        ),
      ),
      child: Text(
        index < text.length ? text[index] : '',
        style: theme.textTheme.headlineSmall,
      ),
    );
  }
}
//////available credit,outstanding balance,overdueanounts,recentorders with their status, and a clear way to place the order.
///show how dashboard looks while loading(shimmer loading) and empty state,and when there is no internet 