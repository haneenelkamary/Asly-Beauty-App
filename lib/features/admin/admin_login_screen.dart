
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../providers/settings_providers.dart';


/// Unlocks the local admin area with a PIN.
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pin = TextEditingController();

  bool _wrong = false;
  bool _loading = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _submit() {
    if (_loading) return;

    setState(() {
      _wrong = false;
    });

    if (!_formKey.currentState!.validate()) return;

    final success = ref
        .read(adminSessionProvider.notifier)
        .unlock(_pin.text.trim());

    if (success) {
      setState(() {
        _loading = true;
      });

      context.go(Routes.admin);
    } else {
      setState(() {
        _wrong = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PageScaffold(
      title: context.t('local_admin'),
      maxWidth: AppSizes.maxFormWidth,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(
              Icons.lock_outline,
              size: 48,
              color: scheme.primary,
            ),

            const SizedBox(height: 12),

            Text(
              context.t('admin_login_title'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            Text(
              context.t('admin_login_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 20),

            AppTextField(
              controller: _pin,
              label: context.t('pin'),
              obscureText: true,
              keyboardType: TextInputType.number,
              autofocus: true,
              onSubmitted: (_) => _submit(),
              validator: (v) =>
                  (v == null || v.trim().isEmpty)
                      ? context.t('required_field')
                      : null,
            ),

            if (_wrong)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  context.t('wrong_pin'),
                  style: TextStyle(color: scheme.error),
                ),
              ),

            const SizedBox(height: 16),

            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(context.t('unlock')),
            ),

            const SizedBox(height: 16),

            
          ],
        ),
      ),
    );
  }
}
