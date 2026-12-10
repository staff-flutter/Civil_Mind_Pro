import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

/// Reached from the link in the "forgot password" email, which encodes
/// the userId and token per the API doc:
///   /api/auth/v1/reset-password/:userId/:token
///
/// NOTE: this screen assumes userId/token get here somehow — most
/// likely your app has (or will need) a way to parse those two values
/// out of the incoming link/deep-link before pushing this page. That
/// link-parsing part isn't something I can build without knowing how
/// your app currently handles deep links (or if it does yet).
class ResetPasswordPage extends StatefulWidget {
  final AppState appState;
  final String userId;
  final String token;
  const ResetPasswordPage({
    super.key,
    required this.appState,
    required this.userId,
    required this.token,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;
  bool _done = false;

  Future<void> _submit() async {
    if (_passwordCtrl.text.isEmpty) {
      setState(() => _error = 'Please enter a new password.');
      return;
    }
    if (_passwordCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await widget.appState.resetPassword(
      userId: widget.userId,
      token: widget.token,
      newPassword: _passwordCtrl.text,
    );

    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (result != null) {
        _error = result;
      } else {
        _done = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDark,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Reset password'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: _done ? _successView() : _formView(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Choose a new password',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 20),
        if (_error != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFFDEEEC),
              border: Border.all(color: const Color(0xFFF3C6C0)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
          ),
        TextField(
          controller: _passwordCtrl,
          obscureText: true,
          enabled: !_submitting,
          decoration: const InputDecoration(hintText: 'New password'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _confirmCtrl,
          obscureText: true,
          enabled: !_submitting,
          decoration: const InputDecoration(hintText: 'Confirm new password'),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Reset password'),
        ),
      ],
    );
  }

  Widget _successView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_outline, size: 40, color: AppColors.accentDark),
        const SizedBox(height: 14),
        const Text('Password reset',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text(
          'You can now log in with your new password.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          child: const Text('Back to log in'),
        ),
      ],
    );
  }
}