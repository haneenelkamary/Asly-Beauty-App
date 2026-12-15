import 'package:flutter/material.dart';

import '../../app/localization/app_localizations.dart';

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  bool destructive = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Text(message)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            backgroundColor: destructive ? scheme.error : null,
            foregroundColor: destructive ? scheme.onError : null,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel ?? ctx.t('confirm')),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Asks for one line of text. Returns null when cancelled. The controller lives inside a StatefulWidget
/// so it is disposed together with the dialog.
Future<String?> promptDialog(
  BuildContext context, {
  required String title,
  String? label,
  String? initial,
  String? Function(String?)? validator,
  TextInputType keyboardType = TextInputType.text,
  bool obscure = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _PromptDialog(
      title: title,
      label: label,
      initial: initial,
      validator: validator,
      keyboardType: keyboardType,
      obscure: obscure,
    ),
  );
}

class _PromptDialog extends StatefulWidget {
  final String title;
  final String? label;
  final String? initial;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final bool obscure;

  const _PromptDialog({
    required this.title,
    this.label,
    this.initial,
    this.validator,
    required this.keyboardType,
    required this.obscure,
  });

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: TextFormField(
            controller: _controller,
            autofocus: true,
            obscureText: widget.obscure,
            keyboardType: widget.keyboardType,
            decoration: InputDecoration(labelText: widget.label),
            validator: widget.validator,
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _submit,
          child: Text(context.t('save')),
        ),
      ],
    );
  }
}
