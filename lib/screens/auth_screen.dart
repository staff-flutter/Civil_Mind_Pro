import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../user_role.dart';
import 'forgot_password_page.dart';

class AuthScreen extends StatefulWidget {
  final AppState appState;
  const AuthScreen({super.key, required this.appState});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  String? error;
  bool _loggingIn = false;

  // Visibility toggles for password fields
  bool _obscureLoginPassword = true;
  bool _obscureSignupPassword = true;
  bool _obscureSignupConfirm = true;

  // Login fields
  final _loginEmail = TextEditingController();
  final _loginPassword = TextEditingController();

  // Signup fields
  final _signupName = TextEditingController();
  final _signupEmail = TextEditingController();
  final _signupOrgName = TextEditingController();
  final _signupPhone = TextEditingController();
  final _signupPassword = TextEditingController();
  final _signupConfirm = TextEditingController();
  UserRole _signupRole = UserRole.designer;
  bool _signingUp = false;

  Future<void> _submitLogin() async {
    setState(() {
      _loggingIn = true;
      error = null;
    });

    final result = await widget.appState.login(_loginEmail.text, _loginPassword.text);

    if (!mounted) return;

    setState(() {
      _loggingIn = false;
      error = result;
    });
  }

  Future<void> _submitSignup() async {
    if (_signupName.text.trim().isEmpty ||
        _signupEmail.text.trim().isEmpty ||
        _signupOrgName.text.trim().isEmpty) {
      setState(() => error = 'Please fill in all required fields.');
      return;
    }

    setState(() {
      _signingUp = true;
      error = null;
    });

    final result = await widget.appState.signUp(
      name: _signupName.text,
      email: _signupEmail.text,
      role: _signupRole,
      password: _signupPassword.text,
      confirmPassword: _signupConfirm.text,
      organizationName: _signupOrgName.text,
      phone: _signupPhone.text.trim().isEmpty ? null : _signupPhone.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _signingUp = false;
      error = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 760;

    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 60,
                    offset: const Offset(0, 30),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isWide) Expanded(child: _buildSidePanel()),
                    Expanded(
                      flex: isWide ? 1 : 1,
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: _buildFormArea(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidePanel() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, AppColors.navyDark],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Text('CM',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 28),
              const Text(
                'Run every project\nwith one shared system.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Users, SOP checklists, and rate masters — kept in sync across your whole team.',
                style: TextStyle(color: Color(0xFFAEC0D3), fontSize: 14, height: 1.6),
              ),
            ],
          ),
          const Text(
            'CivilMind Pro · v1.0 Phase 1',
            style: TextStyle(color: Color(0xFF7C93AB), fontSize: 12, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }

  Widget _buildFormArea() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(child: _tabButton('Log in', isLogin, () => setState(() { isLogin = true; error = null; }))),
              Expanded(child: _tabButton('Create account', !isLogin, () => setState(() { isLogin = false; error = null; }))),
            ],
          ),
        ),
        const SizedBox(height: 28),
        if (error != null) _errorBox(error!),
        if (isLogin) _loginForm() else _signupForm(),
        if (isLogin) ...[
          const SizedBox(height: 18),
          _hintBox(),
        ],
      ],
    );
  }

  Widget _tabButton(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: active
              ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 3)]
              : [],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.text : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFFDEEEC),
        border: Border.all(color: const Color(0xFFF3C6C0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(message, style: const TextStyle(color: AppColors.red, fontSize: 13)),
    );
  }

  Widget _hintBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.accentTint,
        border: Border.all(color: const Color(0xFFBFDACE)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        "Don't have an account yet? Use \"Create account\" to set up a new organization.",
        style: TextStyle(color: AppColors.accentDark, fontSize: 12, height: 1.5),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.4,
        color: AppColors.textMuted,
      ),
    ),
  );

  Widget _loginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Email'),
        TextField(
          controller: _loginEmail,
          enabled: !_loggingIn,
          decoration: const InputDecoration(hintText: 'you@company.com'),
        ),
        const SizedBox(height: 16),
        _label('Password'),
        TextField(
          controller: _loginPassword,
          obscureText: _obscureLoginPassword,
          enabled: !_loggingIn,
          decoration: InputDecoration(
            hintText: 'Password',
            suffixIcon: IconButton(
              icon: Icon(
                _obscureLoginPassword ? Icons.visibility_off : Icons.visibility,
                size: 20,
              ),
              onPressed: () => setState(() => _obscureLoginPassword = !_obscureLoginPassword),
            ),
          ),
          onSubmitted: (_) => _loggingIn ? null : _submitLogin(),
        ),
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _loggingIn ? null : _submitLogin,
          child: _loggingIn
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Log in'),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: _loggingIn
                ? null
                : () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ForgotPasswordPage(appState: widget.appState),
              ),
            ),
            child: const Text('Forgot password?', style: TextStyle(fontSize: 12.5)),
          ),
        ),
      ],
    );
  }

  Widget _signupForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Full name'),
        TextField(
          controller: _signupName,
          enabled: !_signingUp,
          decoration: const InputDecoration(hintText: 'Full name'),
        ),
        const SizedBox(height: 16),
        _label('Email'),
        TextField(
          controller: _signupEmail,
          enabled: !_signingUp,
          decoration: const InputDecoration(hintText: 'you@company.com'),
        ),
        const SizedBox(height: 16),
        _label('Organization name'),
        TextField(
          controller: _signupOrgName,
          enabled: !_signingUp,
          decoration: const InputDecoration(hintText: "e.g. Acme Construction"),
        ),
        const SizedBox(height: 16),
        _label('Phone (optional)'),
        TextField(
          controller: _signupPhone,
          enabled: !_signingUp,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: 'Phone number'),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.info_outline, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                "You'll be the Owner of this new organization.",
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Password and Confirm password fields stacked vertically in a Column
        _label('Password'),
        TextField(
          controller: _signupPassword,
          obscureText: _obscureSignupPassword,
          enabled: !_signingUp,
          decoration: InputDecoration(
            hintText: 'Create a password',
            suffixIcon: IconButton(
              icon: Icon(
                _obscureSignupPassword ? Icons.visibility_off : Icons.visibility,
                size: 20,
              ),
              onPressed: () => setState(() => _obscureSignupPassword = !_obscureSignupPassword),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _label('Confirm password'),
        TextField(
          controller: _signupConfirm,
          obscureText: _obscureSignupConfirm,
          enabled: !_signingUp,
          decoration: InputDecoration(
            hintText: 'Repeat password',
            suffixIcon: IconButton(
              icon: Icon(
                _obscureSignupConfirm ? Icons.visibility_off : Icons.visibility,
                size: 20,
              ),
              onPressed: () => setState(() => _obscureSignupConfirm = !_obscureSignupConfirm),
            ),
          ),
        ),
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _signingUp ? null : _submitSignup,
          child: _signingUp
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Create account & log in'),
        ),
      ],
    );
  }
}