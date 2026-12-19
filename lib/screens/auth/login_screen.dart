import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/validators.dart';
import 'signup_screen.dart';
import 'widgets/auth_layout.dart';
import 'widgets/auth_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      // Wrapper switches to HomeScreen when the auth state changes.
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text, // never trim passwords
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message ?? 'Login failed')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      formKey: _formKey,
      title: 'Welcome Back',
      subtitle: 'Login to continue',
      submitLabel: 'Login',
      loading: _loading,
      onSubmit: _login,
      footerLabel: 'Create new account',
      onFooterTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SignupScreen()),
      ),
      fields: [
        AuthTextField(
          controller: _emailController,
          label: 'Email',
          icon: Icons.email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: Validators.email,
        ),
        AuthTextField(
          controller: _passwordController,
          label: 'Password',
          icon: Icons.lock,
          obscureText: _obscure,
          autofillHints: const [AutofillHints.password],
          suffixIcon: PasswordVisibilityToggle(
            obscured: _obscure,
            onToggle: () => setState(() => _obscure = !_obscure),
          ),
          validator: Validators.password,
        ),
      ],
    );
  }
}
