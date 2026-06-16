// lib/screens/auth/welcome_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      // ← Explicit white — prevents the green theme flash
      backgroundColor: AppColors.white,
      body: Container(
        color: AppColors.white,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    SizedBox(height: screenH * 0.06),
                    // ── Logo ────────────────────────────
                    const _Logo(),
                    const SizedBox(height: 16),
                    Text('QueueSmart SL',
                        style: AppTextStyles.headlineLarge),
                    const SizedBox(height: 6),
                    Text('Skip the queue. Skip the paperwork.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMedium
                            .copyWith(fontSize: 14)),
                    const SizedBox(height: 32),
                    // ── Illustration ─────────────────────
                    const _BankTellerIllustration(),
                    const Spacer(),
                    // ── Buttons ──────────────────────────
                    AppButton(
                      label: 'Login',
                      onPressed: () =>
                          _showAuthSheet(context, isLogin: true),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Sign Up',
                      isOutline: true,
                      onPressed: () =>
                          _showAuthSheet(context, isLogin: false),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAuthSheet(BuildContext context, {required bool isLogin}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AuthSheet(isLogin: isLogin),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Logo
// ─────────────────────────────────────────────────────────
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.28),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Center(
        child: Text('🏦', style: TextStyle(fontSize: 38)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Bank teller illustration — emoji-based
// ─────────────────────────────────────────────────────────
class _BankTellerIllustration extends StatelessWidget {
  const _BankTellerIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          // ── Bank counter row ──────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Queue of customers (left side)
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _QueuePerson(emoji: '🧍', label: 'A21', highlight: false),
                    const SizedBox(width: 8),
                    _QueuePerson(emoji: '🧍', label: 'A22', highlight: false),
                    const SizedBox(width: 8),
                    _QueuePerson(emoji: '🧍‍♀️', label: 'A23', highlight: true),
                  ],
                ),
              ),

              // Divider / counter window
              Container(
                width: 2,
                height: 64,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),

              // Teller (right side)
              Column(
                children: [
                  const Text('🧑‍💼',
                      style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Teller',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Counter desk bar ─────────────────────────
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(5),
            ),
          ),

          const SizedBox(height: 14),

          // ── Queue number display ─────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.queue, color: AppColors.primary, size: 16),
              const SizedBox(width: 6),
              Text(
                'Now serving: A23',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 6),
              const Text('✅', style: TextStyle(fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}

class _QueuePerson extends StatelessWidget {
  final String emoji;
  final String label;
  final bool   highlight;

  const _QueuePerson({
    required this.emoji,
    required this.label,
    required this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (highlight)
          Container(
            margin: const EdgeInsets.only(bottom: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        Text(emoji,
            style: TextStyle(fontSize: highlight ? 32 : 26)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// Auth bottom sheet
// ─────────────────────────────────────────────────────────
class _AuthSheet extends StatefulWidget {
  final bool isLogin;
  const _AuthSheet({required this.isLogin});

  @override
  State<_AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<_AuthSheet> {
  late bool _isLogin;
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _nameCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _obscure    = true;

  @override
  void initState() {
    super.initState();
    _isLogin = widget.isLogin;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth    = context.watch<AuthProvider>();
    final padding = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + padding),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _isLogin ? 'Welcome back!' : 'Create account',
                style: AppTextStyles.headlineMedium,
              ),
              Text(
                _isLogin
                    ? 'Sign in to your QueueSmart account'
                    : 'Join QueueSmart SL today',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 24),

              if (!_isLogin) ...[
                _field(_nameCtrl, 'Full name', Icons.person_outline,
                    validator: _notEmpty),
                const SizedBox(height: 14),
                _field(_phoneCtrl, 'Phone number', Icons.phone_outlined,
                    type: TextInputType.phone, validator: _notEmpty),
                const SizedBox(height: 14),
              ],

              _field(_emailCtrl, 'Email address', Icons.email_outlined,
                  type: TextInputType.emailAddress, validator: _email),
              const SizedBox(height: 14),
              _field(_passCtrl, 'Password', Icons.lock_outline,
                  obscure: _obscure,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textHint,
                    ),
                    onPressed: () =>
                        setState(() => _obscure = !_obscure),
                  ),
                  validator: _notEmpty),
              const SizedBox(height: 8),

              if (auth.errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          auth.errorMessage!,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),
              AppButton(
                label:     _isLogin ? 'Login' : 'Sign Up',
                isLoading: auth.isLoading,
                onPressed: () => _submit(context, auth),
              ),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _isLogin = !_isLogin;
                    auth.clearError();
                  }),
                  child: RichText(
                    text: TextSpan(
                      style: AppTextStyles.bodyMedium,
                      children: [
                        TextSpan(
                          text: _isLogin
                              ? "Don't have an account? "
                              : 'Already have an account? ',
                        ),
                        TextSpan(
                          text: _isLogin ? 'Sign Up' : 'Login',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool obscure = false,
    TextInputType type = TextInputType.text,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller:   ctrl,
      obscureText:  obscure,
      keyboardType: type,
      validator:    validator,
      decoration: InputDecoration(
        labelText:  label,
        prefixIcon: Icon(icon, color: AppColors.textHint, size: 20),
        suffixIcon: suffix,
      ),
    );
  }

  Future<void> _submit(BuildContext context, AuthProvider auth) async {
    if (!_formKey.currentState!.validate()) return;
    bool ok;
    if (_isLogin) {
      ok = await auth.signIn(_emailCtrl.text, _passCtrl.text);
    } else {
      ok = await auth.signUp(
        email:    _emailCtrl.text,
        password: _passCtrl.text,
        fullName: _nameCtrl.text,
        phone:    _phoneCtrl.text,
      );
    }
    if (ok && context.mounted) Navigator.of(context).pop();
  }

  String? _notEmpty(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _email(String? v) =>
      (v == null || !v.contains('@')) ? 'Enter a valid email' : null;
}
