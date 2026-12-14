import 'package:flutter/material.dart';

import '../../../core/layout/app_breakpoints.dart';
import '../../../core/widgets/server_settings_dialog.dart';
import '../../../models/user_model.dart';
import '../services/auth_service.dart';
import '../views/desktop/login_desktop_view.dart';
import '../views/mobile/login_mobile_view.dart';
import '../views/shared/login_form_card.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({required this.onLoggedIn, super.key});

  final ValueChanged<UserModel> onLoggedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _service = AuthService();
  bool _loading = false;
  String? _error;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await _service.login(_username.text, _password.text);
      if (mounted) widget.onLoggedIn(user);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = LoginFormCard(
      formKey: _formKey,
      usernameController: _username,
      passwordController: _password,
      loading: _loading,
      error: _error,
      obscurePassword: _obscurePassword,
      onToggleObscure: () =>
          setState(() => _obscurePassword = !_obscurePassword),
      onSubmit: _submit,
      onOpenSettings: () => showServerSettingsDialog(context),
    );

    return AppBreakpoints.isDesktop(context)
        ? LoginDesktopView(form: form)
        : LoginMobileView(form: form);
  }
}
