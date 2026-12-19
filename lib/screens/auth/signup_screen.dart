import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../repositories/user_repository.dart';
import 'widgets/auth_layout.dart';
import 'widgets/auth_text_field.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final email = _emailController.text.trim();
    String? error;
    UserCredential? credential;
    try {
      credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: _passwordController.text, // never trim passwords
      );
    } on FirebaseAuthException catch (e) {
      error = switch (e.code) {
        'email-already-in-use' => 'Email is already in use',
        'weak-password' => 'Password is too weak',
        'invalid-email' => 'Enter a valid email',
        _ => e.message ?? 'Signup failed',
      };
    }

    if (credential?.user case final user?) {
      try {
        // HomeScreen listens to the name, so it appears as soon as this lands.
        await UserRepository().createProfile(
          uid: user.uid,
          name: _nameController.text.trim(),
          email: email,
        );
      } catch (e) {
        // Undo the half-finished signup so the same email can be retried
        // instead of failing with "Email is already in use".
        await user.delete().catchError((_) {});
        final reason = e is FirebaseException && e.code == 'permission-denied'
            ? 'the Firebase database rules denied access'
            : '$e';
        error = 'Signup failed: could not save your profile ($reason).';
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    } else {
      // Signed in now; Wrapper already shows HomeScreen underneath.
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toggle = PasswordVisibilityToggle(
      obscured: _obscure,
      onToggle: () => setState(() => _obscure = !_obscure),
    );

    return AuthLayout(
      formKey: _formKey,
      title: 'Create Account',
      subtitle: 'Sign up to get started',
      submitLabel: 'Sign Up',
      loading: _loading,
      onSubmit: _signup,
      footerLabel: 'Already have an account? Login',
      onFooterTap: () => Navigator.pop(context),
      fields: [
        AuthTextField(
          controller: _nameController,
          label: 'Name',
          icon: Icons.person,
          autofillHints: const [AutofillHints.name],
          validator: Validators.name,
        ),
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
          autofillHints: const [AutofillHints.newPassword],
          suffixIcon: toggle,
          validator: Validators.password,
        ),
        AuthTextField(
          controller: _confirmPasswordController,
          label: 'Confirm Password',
          icon: Icons.lock,
          obscureText: _obscure,
          validator: (value) => value != _passwordController.text
              ? 'Passwords do not match'
              : null,
        ),
      ],
    );
  }
}
