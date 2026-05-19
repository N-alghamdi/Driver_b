import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _emailSent = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final success = await auth.sendPasswordResetEmail(_emailController.text.trim());
    if (success && mounted) {
      setState(() => _emailSent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: _emailSent ? _buildSuccessView() : _buildFormView(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 90, height: 90,
        decoration: BoxDecoration(
          gradient: AppColors.safeGradient, borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: AppColors.safe.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 10))],
        ),
        child: const Icon(Icons.check_circle_outline, size: 48, color: Colors.white),
      ),
      const SizedBox(height: 32),
      const Text('Check Your Email!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
      const SizedBox(height: 12),
      Text('A password reset link has been sent to:\n${_emailController.text}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5)),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.safe.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.safe.withValues(alpha: 0.2)),
        ),
        child: const Row(children: [
          Icon(Icons.mark_email_read_outlined, color: AppColors.safe, size: 18),
          SizedBox(width: 10),
          Expanded(child: Text(
            'Check your inbox and click the link to reset your password. Check spam if you don\'t see it.',
            style: TextStyle(color: AppColors.safeLight, fontSize: 11, height: 1.4),
          )),
        ]),
      ),
      const SizedBox(height: 32),
      SizedBox(
        width: double.infinity, height: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(14)),
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            child: const Text('Back to Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    ]);
  }

  Widget _buildFormView() {
    return Form(
      key: _formKey,
      child: Column(children: [
        Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios, color: AppColors.textSecondary))),
        const SizedBox(height: 30),
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            gradient: AppColors.warningGradient, borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: AppColors.warning.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 10))],
          ),
          child: const Icon(Icons.lock_reset_outlined, size: 48, color: Colors.white),
        ),
        const SizedBox(height: 28),
        const Text('Forgot Password?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 10),
        const Text("Enter your email address and we'll\nreset your password.", textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: const Row(children: [
            Icon(Icons.email_outlined, color: AppColors.primaryLight, size: 18),
            SizedBox(width: 10),
            Expanded(child: Text(
              'Enter the email you used to register. Firebase will send a real reset link to your inbox.',
              style: TextStyle(color: AppColors.primaryLight, fontSize: 11, height: 1.4),
            )),
          ]),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Email address', prefixIcon: Icon(Icons.email_outlined)),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Please enter your email';
            if (!value.contains('@')) return 'Enter a valid email';
            return null;
          },
        ),
        const SizedBox(height: 24),
        Consumer<AuthService>(builder: (context, auth, _) {
          if (auth.error != null) {
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.danger.withValues(alpha: 0.3))),
              child: Row(children: [
                const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(auth.error!, style: const TextStyle(color: AppColors.danger, fontSize: 13))),
              ]),
            );
          }
          return const SizedBox.shrink();
        }),
        Consumer<AuthService>(builder: (context, auth, _) {
          return SizedBox(
            width: double.infinity, height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 6))]),
              child: ElevatedButton(
                onPressed: auth.isLoading ? null : _handleReset,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: auth.isLoading
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Reset Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          );
        }),
        const SizedBox(height: 28),
        GestureDetector(onTap: () => Navigator.pop(context), child: const Text('Back to Login', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))),
        const SizedBox(height: 30),
      ]),
    );
  }
}
