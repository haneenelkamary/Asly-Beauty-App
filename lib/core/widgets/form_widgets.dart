import 'package:flutter/material.dart';

/// Text field used by every form of the app (same look, same behaviour).
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helper;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final bool obscureText;
  final IconData? prefixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helper,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.obscureText = false,
    this.prefixIcon,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      maxLength: maxLength,
      obscureText: obscureText,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      autofocus: autofocus,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 3,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}

/// Title of a form group. Also shows a validation message under the chips.
class _FieldFrame extends StatelessWidget {
  final String label;
  final String? errorText;
  final Widget child;

  const _FieldFrame({required this.label, required this.errorText, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        child,
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(errorText!, style: TextStyle(color: scheme.error, fontSize: 12.5)),
          ),
      ],
    );
  }
}

/// Choose exactly one option (chips) inside a Form, with validation.
class SingleChoiceFormField extends FormField<String> {
  SingleChoiceFormField({
    super.key,
    required String label,
    required List<MapEntry<String, String>> options,
    super.initialValue,
    super.validator,
    super.onSaved,
  }) : super(
         builder: (field) => _FieldFrame(
           label: label,
           errorText: field.errorText,
           child: Wrap(
             spacing: 8,
             runSpacing: 8,
             children: [
               for (final o in options)
                 ChoiceChip(
                   label: Text(o.value),
                   selected: field.value == o.key,
                   onSelected: (_) => field.didChange(o.key),
                 ),
             ],
           ),
         ),
       );
}

/// Choose several options (chips) inside a Form, with validation. [maxSelection] 0 means no limit.
class MultiChoiceFormField extends FormField<List<String>> {
  MultiChoiceFormField({
    super.key,
    required String label,
    required List<MapEntry<String, String>> options,
    super.initialValue = const [],
    super.validator,
    super.onSaved,
    int maxSelection = 0,
  }) : super(
         builder: (field) {
           final selected = field.value ?? const <String>[];
           return _FieldFrame(
             label: label,
             errorText: field.errorText,
             child: Wrap(
               spacing: 8,
               runSpacing: 8,
               children: [
                 for (final o in options)
                   FilterChip(
                     label: Text(o.value),
                     selected: selected.contains(o.key),
                     onSelected: (on) {
                       final next = [...selected];
                       if (on) {
                         if (maxSelection > 0 && next.length >= maxSelection) return;
                         next.add(o.key);
                       } else {
                         next.remove(o.key);
                       }
                       field.didChange(next);
                     },
                   ),
               ],
             ),
           );
         },
       );
}
