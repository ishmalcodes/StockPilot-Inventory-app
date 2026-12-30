import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../services/auth_service.dart';
import '../widgets/saas_ui.dart';

/// Shows the app when signed in, and the login screen when signed out.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.backgroundCream,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primarySage),
            ),
          );
        }
        final user = snapshot.data;
        if (user != null) {
          return MainNavigationScreen(key: ValueKey(user.uid));
        }
        return const LoginScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _shopName = TextEditingController();
  final _ownerName = TextEditingController();
  String _businessType = kBusinessCategoryPresets.keys.first;

  bool _isLogin = true;
  bool _loading = false;
  bool _hidePassword = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _shopName.dispose();
    _ownerName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      if (_isLogin) {
        await AuthService.signIn(_email.text, _password.text);
      } else {
        await AuthService.signUp(
          email: _email.text,
          password: _password.text,
          shopName: _shopName.text,
          ownerName: _ownerName.text,
          businessType: _businessType,
        );
      }
      // AuthGate switches to the app automatically.
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = 'Type your email above first, then tap "Forgot password".';
        _info = null;
      });
      return;
    }
    try {
      await AuthService.resetPassword(email);
      if (mounted) {
        setState(() {
          _error = null;
          _info = 'Password reset email sent. Check your inbox.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.friendlyError(e));
    }
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.surfaceCreamLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primarySage, width: 1.8),
      ),
    );
  }

  Widget _modeTab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _loading ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 42),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.primarySage : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.onAccent : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: FloatingBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StockPilotMark(
                      size: 46,
                      subtitle: 'Smart business & inventory control',
                    ),
                    const SizedBox(height: 24),
                    SaasCard(
                      radius: 22,
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Segmented mode toggle
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundCream,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  _modeTab('Log in', _isLogin, () {
                                    setState(() {
                                      _isLogin = true;
                                      _error = null;
                                      _info = null;
                                    });
                                  }),
                                  _modeTab('Create account', !_isLogin, () {
                                    setState(() {
                                      _isLogin = false;
                                      _error = null;
                                      _info = null;
                                    });
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _isLogin
                                  ? 'Welcome back'
                                  : 'Set up your business workspace',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textCharcoal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isLogin
                                  ? 'Sign in to manage your inventory, sales & reports.'
                                  : 'Each registered business gets its own private cloud workspace.',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (!_isLogin) ...[
                              TextFormField(
                                controller: _shopName,
                                textCapitalization: TextCapitalization.words,
                                style: const TextStyle(color: AppColors.textCharcoal),
                                decoration: _decoration(
                                    'Shop / business name', Icons.storefront_outlined),
                                validator: (v) =>
                                    (v ?? '').trim().isEmpty
                                        ? 'Shop name is required'
                                        : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _ownerName,
                                textCapitalization: TextCapitalization.words,
                                style: const TextStyle(color: AppColors.textCharcoal),
                                decoration: _decoration(
                                    'Owner name', Icons.person_outline),
                                validator: (v) =>
                                    (v ?? '').trim().isEmpty
                                        ? 'Owner name is required'
                                        : null,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: _businessType,
                                dropdownColor: AppColors.surfaceCreamLight,
                                style: GoogleFonts.poppins(
                                  color: AppColors.textCharcoal,
                                  fontSize: 14,
                                ),
                                decoration: _decoration(
                                  'Business type',
                                  Icons.category_outlined,
                                ),
                                items: kBusinessCategoryPresets.keys
                                    .map(
                                      (type) => DropdownMenuItem(
                                        value: type,
                                        child: Text(type),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _businessType = v);
                                  }
                                },
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              style: const TextStyle(color: AppColors.textCharcoal),
                              decoration:
                                  _decoration('Email', Icons.email_outlined),
                              validator: (v) {
                                final value = (v ?? '').trim();
                                if (value.isEmpty) return 'Email is required';
                                if (!value.contains('@') ||
                                    !value.contains('.')) {
                                  return 'Enter a valid email';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _hidePassword,
                              style: const TextStyle(color: AppColors.textCharcoal),
                              decoration: _decoration(
                                'Password',
                                Icons.lock_outline,
                                suffix: IconButton(
                                  tooltip: _hidePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  icon: Icon(
                                    _hidePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                      () => _hidePassword = !_hidePassword),
                                ),
                              ),
                              validator: (v) {
                                if ((v ?? '').isEmpty) {
                                  return 'Password is required';
                                }
                                if (!_isLogin && v!.length < 6) {
                                  return 'Use at least 6 characters';
                                }
                                return null;
                              },
                              onFieldSubmitted: (_) => _submit(),
                            ),
                            if (_isLogin)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _forgotPassword,
                                  child: Text(
                                    'Forgot password?',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: AppColors.primarySage,
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 14),
                            if (_error != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.errorRedLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.errorRed.withAlpha(90),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline,
                                        size: 18, color: AppColors.errorRed),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: AppColors.textCharcoal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_info != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.successGreenLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.successGreen.withAlpha(90),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle_outline,
                                        size: 18, color: AppColors.successGreen),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _info!,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: AppColors.textCharcoal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primarySage,
                                  foregroundColor: AppColors.onAccent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.onAccent,
                                        ),
                                      )
                                    : Text(
                                        _isLogin
                                            ? 'Log in to workspace'
                                            : 'Create business account',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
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
}