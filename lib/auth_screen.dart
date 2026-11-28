import 'dart:async';

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_shell.dart';
import 'auth_service.dart';
import 'legal_content.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isLogin = true;
  bool _acceptedPolicies = false;
  String _role = UserRole.student;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    if (!_isLogin && !_acceptedPolicies) {
      setState(() {
        _errorMessage =
            'Please accept the Terms of Service and Privacy Policy.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final String? error = _isLogin
        ? await AuthService.login(
            email: _emailController.text,
            password: _passwordController.text,
            role: _role,
          )
        : await AuthService.register(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
            role: _role,
          );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _loading = false;
        _errorMessage = error;
      });
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const AppShell()),
    );
  }

  void _toggleMode() {
    setState(() {
      _isLogin = !_isLogin;
      _acceptedPolicies = false;
      _errorMessage = null;
      _obscurePassword = true;
    });
    _formKey.currentState?.reset();
    _nameController.clear();
    _emailController.clear();
    _passwordController.clear();
  }

  void _changeRole(String role) {
    if (_loading) return;
    setState(() {
      _role = role;
      _errorMessage = null;
    });
  }

  Future<void> _forgotPassword() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _ForgotPasswordDialog(initialEmail: _emailController.text.trim()),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset link sent. Please check your email (and spam folder).',
          ),
        ),
      );
    }
  }

  Widget _logo({bool light = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: light
                ? Colors.white.withValues(alpha: 0.14)
                : AppColors.brandSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.menu_book_rounded,
            size: 27,
            color: light ? Colors.white : AppColors.brand,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'TaskMind.',
          style: TextStyle(
            fontSize: 27,
            letterSpacing: -0.8,
            fontWeight: FontWeight.w800,
            color: light ? Colors.white : AppColors.text,
          ),
        ),
      ],
    );
  }

  Widget _brandFeature(IconData icon, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFFC5E5D8), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  color: Color(0xFFC5E5D8),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _brandPanel() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF17343B), Color(0xFF234C43), Color(0xFF326253)],
        ),
        borderRadius: BorderRadius.zero,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -110,
            right: -110,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.07),
                  width: 40,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -130,
            left: -120,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.035),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _logo(light: true),
                const SizedBox(height: 44),
                const Text(
                  'YOUR CONNECTED ACADEMIC WORKSPACE',
                  style: TextStyle(
                    color: Color(0xFFA9D8C5),
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'A smarter way to learn and teach.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    height: 1.15,
                    letterSpacing: -1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Bring your classrooms, assignments, schedules, and academic progress together in one organized space.',
                  style: TextStyle(
                    color: Color(0xFFC5E5D8),
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 32),
                _brandFeature(
                  Icons.school_outlined,
                  'Organized classrooms',
                  'Connect students and instructors.',
                ),
                const SizedBox(height: 18),
                _brandFeature(
                  Icons.calendar_month_outlined,
                  'Manage academic deadlines',
                  'Stay updated on upcoming activities.',
                ),
                const SizedBox(height: 18),
                _brandFeature(
                  Icons.insights_outlined,
                  'Track student progress',
                  'View assignments, submissions, and grades.',
                ),
                const SizedBox(height: 32),
                Divider(color: Colors.white.withValues(alpha: 0.18)),
                const SizedBox(height: 12),
                const Text(
                  'LEARN  /  ORGANIZE  /  ACHIEVE',
                  style: TextStyle(
                    color: Color(0xFFA9D8C5),
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleCard(String role, String title, IconData icon) {
    final selected = _role == role;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.brandSoft : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? AppColors.brand : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _loading ? null : () => _changeRole(role),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
              child: Column(
                children: [
                  Icon(
                    icon,
                    size: 24,
                    color: selected ? AppColors.text : AppColors.brand,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: selected ? AppColors.text : AppColors.textMuted,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
    String label,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.bg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.brand, width: 1.5),
      ),
    );
  }

  Widget _errorBox() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.redBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.redBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 19, color: AppColors.redText),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: AppColors.redText,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPolicy(bool privacy) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        scrollable: true,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              privacy ? Icons.shield_outlined : Icons.description_outlined,
              color: AppColors.brand,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(privacy ? 'Privacy Policy' : 'Terms of Service'),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SelectableText(
            privacy ? taskMindPrivacy : taskMindTerms,
            style: TextStyle(color: AppColors.text, fontSize: 13, height: 1.6),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _policyLinks() {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        TextButton(
          onPressed: () => _showPolicy(true),
          child: const Text('Privacy Policy', style: TextStyle(fontSize: 12)),
        ),
        TextButton(
          onPressed: () => _showPolicy(false),
          child: const Text('Terms of Service', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Widget _policyAgreement() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Checkbox(
                value: _acceptedPolicies,
                activeColor: AppColors.brand,
                onChanged: _loading
                    ? null
                    : (value) => setState(() {
                        _acceptedPolicies = value ?? false;
                        _errorMessage = null;
                      }),
              ),
              Expanded(
                child: Text(
                  'I have read the Privacy Policy and agree to the Terms of Service.',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          _policyLinks(),
        ],
      ),
    );
  }

  Widget _authForm(bool wide) {
    final roleLabel = UserRole.label(_role);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.all(wide ? 32 : 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(wide ? 0 : 24),
        border: wide ? null : Border.all(color: AppColors.border),
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!wide) ...[_logo(), const SizedBox(height: 24)],

              Text(
                'ACADEMIC WORKSPACE',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                _isLogin ? 'Welcome back' : 'Create your account',
                style: TextStyle(
                  fontSize: 29,
                  letterSpacing: -0.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                _isLogin
                    ? 'Sign in to continue to TaskMind.'
                    : 'Get started with your academic workspace.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),

              const SizedBox(height: 22),

              Text(
                _isLogin ? 'Sign in as' : 'Register as',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 9),

              Row(
                children: [
                  _roleCard(UserRole.student, 'Student', Icons.school_outlined),
                  const SizedBox(width: 10),
                  _roleCard(
                    UserRole.instructor,
                    'Instructor',
                    Icons.badge_outlined,
                  ),
                ],
              ),

              const SizedBox(height: 18),

              if (_errorMessage != null) ...[
                _errorBox(),
                const SizedBox(height: 12),
              ],

              if (!_isLogin) ...[
                TextFormField(
                  controller: _nameController,
                  enabled: !_loading,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  decoration: _fieldDecoration(
                    'Full name',
                    Icons.person_outline,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your full name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _emailController,
                enabled: !_loading,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                decoration: _fieldDecoration(
                  'Email address',
                  Icons.mail_outline,
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';

                  if (email.isEmpty) {
                    return 'Please enter your email';
                  }

                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                    return 'Please enter a valid email address';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _passwordController,
                enabled: !_loading,
                obscureText: _obscurePassword,
                autofillHints: [
                  _isLogin ? AutofillHints.password : AutofillHints.newPassword,
                ],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: _fieldDecoration(
                  'Password',
                  Icons.lock_outline,
                  suffix: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                            _obscurePassword = !_obscurePassword;
                          }),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your password';
                  }

                  if (!_isLogin && value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }

                  return null;
                },
              ),

              if (_isLogin)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _loading ? null : _forgotPassword,
                    child: Text(
                      'Forgot password?',
                      style: TextStyle(
                        color: AppColors.brand,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(height: 16),

              const SizedBox(height: 5),

              if (!_isLogin) ...[
                _policyAgreement(),
                const SizedBox(height: 12),
              ],

              FilledButton(
                onPressed: _loading || (!_isLogin && !_acceptedPolicies)
                    ? null
                    : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _loading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onPrimary,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _isLogin
                                  ? 'Sign in as $roleLabel'
                                  : 'Create $roleLabel account',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.arrow_forward_rounded, size: 19),
                        ],
                      ),
              ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: _loading ? null : _toggleMode,
                child: Text(
                  _isLogin
                      ? 'New to TaskMind? Create an account'
                      : 'Already have an account? Sign in',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.brand,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              if (_isLogin) ...[
                Text(
                  'Manage classrooms, assignments, submissions, and academic progress in one workspace.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
                _policyLinks(),
              ],

              Divider(color: AppColors.border),

              const SizedBox(height: 6),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Account access powered by Firebase',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _connectedAuthLayout() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 10, child: _brandPanel()),
            Expanded(flex: 9, child: Center(child: _authForm(true))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bc) {
            final wide = bc.maxWidth >= 900;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(wide ? 24 : 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1100 : 460),
                  child: wide ? _connectedAuthLayout() : _authForm(false),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  const _ForgotPasswordDialog({required this.initialEmail});

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail,
  );
  Timer? _timer;
  bool _sending = false;
  bool _sent = false;
  int _cooldown = 0;
  String _sentTo = '';
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    // Firebase Authentication emails the reset link to this address.
    final err = await AuthService.sendPasswordReset(email);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _sending = false;
        _error = err;
      });
      return;
    }
    setState(() {
      _sending = false;
      _sent = true;
      _sentTo = email;
    });
    _startCooldown();
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Check your email'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.mark_email_read_outlined,
                size: 48,
                color: AppColors.brand,
              ),
              const SizedBox(height: 12),
              Text(
                'If an account exists for $_sentTo, a password reset link will be sent.',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              const Text(
                'Open the email, click the link, and set a new password. '
                "Can't find it? Check Spam / Promotions, and make sure this "
                'is the email you signed up with.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: (_sending || _cooldown > 0) ? null : _send,
            child: Text(_cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            child: const Text('Done'),
          ),
        ],
      );
    }

    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Reset your password'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter your account email and we'll send you a link to reset your password.",
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              onSubmitted: (_) => _sending ? null : _send(),
              decoration: InputDecoration(
                labelText: 'Email Address',
                border: const OutlineInputBorder(),
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _sending ? null : _send,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
          ),
          child: _sending
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Send link'),
        ),
      ],
    );
  }
}
