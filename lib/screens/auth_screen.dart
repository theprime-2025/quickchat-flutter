import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/theme_controller.dart';
import '../widgets/glass_surface.dart';

/// Combined Login and Sign Up screen supporting Email, Username, and Phone
/// Number with Light/Black Dark glass theme toggle and creator highlight.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    if (_isLoading) return;
    setState(() => _isLoginMode = !_isLoginMode);
    _formKey.currentState?.reset();
  }

  String _mapAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account already exists for that email address.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid login credentials. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : const Color(0xFF4F46E5),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<String?> _resolveEmailForLogin(String identifier) async {
    final cleaned = identifier.trim();
    if (cleaned.contains('@') && !cleaned.startsWith('@')) return cleaned;

    final normalizedUsername = cleaned.replaceFirst(RegExp(r'^@+'), '');
    final usersRef = FirebaseFirestore.instance.collection('users');

    final byUsername = await usersRef
        .where('username', isEqualTo: normalizedUsername.toLowerCase())
        .limit(1)
        .get();
    if (byUsername.docs.isNotEmpty) {
      return byUsername.docs.first.data()['email'] as String?;
    }

    final byPhone = await usersRef
        .where('phoneNumber', isEqualTo: cleaned)
        .limit(1)
        .get();
    if (byPhone.docs.isNotEmpty) {
      return byPhone.docs.first.data()['email'] as String?;
    }

    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    final fullName = _nameController.text.trim();
    final username = _usernameController.text
        .trim()
        .replaceFirst(RegExp(r'^@+'), '')
        .toLowerCase();
    final phone = _phoneController.text.trim();

    if (!ThemeController.firebaseReady) {
      if (!_isLoginMode) {
        if (fullName.isNotEmpty) ThemeController.localName = fullName;
        if (username.isNotEmpty) ThemeController.localUsername = username;
        if (phone.isNotEmpty) ThemeController.localPhone = phone;
        if (identifier.isNotEmpty) ThemeController.localEmail = identifier;
      }
      if (mounted) setState(() => _isLoading = false);
      ThemeController.localSignedIn.value = true;
      return;
    }

    try {
      if (_isLoginMode) {
        final email = await _resolveEmailForLogin(identifier);
        if (email == null || email.isEmpty) {
          _showSnack(
            'No account found for that email, username, or phone number.',
            isError: true,
          );
          return;
        }
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: identifier,
              password: password,
            );
        final user = credential.user;
        if (user != null) {
          await user.updateDisplayName(fullName);
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'uid': user.uid,
                'name': fullName,
                'username': username,
                'phoneNumber': phone,
                'email': identifier,
                'createdAt': FieldValue.serverTimestamp(),
              });
        }
      }
    } on FirebaseAuthException catch (e) {
      _showSnack(_mapAuthError(e), isError: true);
    } catch (_) {
      _showSnack('Something went wrong. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? Colors.white : const Color(0xFF1E1B4B);
    final subColor = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF334155);

    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // Theme Toggle (top right)
              Positioned(
                top: 10,
                right: 16,
                child: GlassContainer(
                  borderRadius: 999,
                  blurSigma: 18,
                  padding: EdgeInsets.zero,
                  child: IconButton(
                    tooltip: isDark ? 'Switch to Light' : 'Switch to Black',
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      color: isDark
                          ? const Color(0xFFFDE047)
                          : const Color(0xFF312E81),
                      size: 20,
                    ),
                    onPressed: ThemeController.toggleTheme,
                  ),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 28,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: GlassContainer(
                            borderRadius: 24,
                            blurSigma: 18,
                            padding: const EdgeInsets.all(15),
                            child: const Icon(
                              Icons.chat_bubble_rounded,
                              size: 36,
                              color: Color(0xFF6366F1),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'QuickChat',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isLoginMode
                              ? 'Sign in with Email, @username, or Phone Number'
                              : 'Create your profile & get your QR ID',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: subColor, fontSize: 13),
                        ),
                        const SizedBox(height: 22),
                        GlassContainer(
                          borderRadius: 26,
                          blurSigma: 24,
                          padding: const EdgeInsets.all(22),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _isLoginMode
                                      ? 'Welcome Back'
                                      : 'Create Account',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: headingColor,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (!_isLoginMode) ...[
                                  TextFormField(
                                    controller: _nameController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    enabled: !_isLoading,
                                    decoration: const InputDecoration(
                                      labelText: 'Full Name',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().length < 2) {
                                        return 'Enter your full name.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _usernameController,
                                    textInputAction: TextInputAction.next,
                                    autocorrect: false,
                                    enabled: !_isLoading,
                                    decoration: const InputDecoration(
                                      labelText: 'Username',
                                      prefixIcon: Icon(Icons.alternate_email),
                                    ),
                                    validator: (value) {
                                      final clean = (value ?? '')
                                          .trim()
                                          .replaceFirst(RegExp(r'^@+'), '');
                                      if (clean.length < 3) {
                                        return 'At least 3 characters.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    enabled: !_isLoading,
                                    decoration: const InputDecoration(
                                      labelText: 'Phone Number',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                    ),
                                    validator: (value) {
                                      final digits = (value ?? '').replaceAll(
                                        RegExp(r'\D'),
                                        '',
                                      );
                                      if (digits.length < 10) {
                                        return 'Enter a valid phone number.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextFormField(
                                  controller: _identifierController,
                                  keyboardType: _isLoginMode
                                      ? TextInputType.text
                                      : TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  enabled: !_isLoading,
                                  decoration: InputDecoration(
                                    labelText: _isLoginMode
                                        ? 'Email, @username, or Phone'
                                        : 'Email Address',
                                    prefixIcon: Icon(
                                      _isLoginMode
                                          ? Icons.badge_outlined
                                          : Icons.email_outlined,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Required field.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  enabled: !_isLoading,
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.length < 6) {
                                      return 'At least 6 characters.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF4F46E5),
                                        Color(0xFF06B6D4),
                                      ],
                                    ),
                                  ),
                                  child: FilledButton(
                                    onPressed: _isLoading ? null : _submit,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            _isLoginMode
                                                ? 'Login'
                                                : 'Create Account',
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: GlassContainer(
                            borderRadius: 999,
                            blurSigma: 16,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _isLoginMode
                                      ? "Don't have an account?"
                                      : 'Already have an account?',
                                  style: TextStyle(
                                    color: subColor,
                                    fontSize: 13,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _isLoading ? null : _toggleMode,
                                  child: Text(
                                    _isLoginMode ? 'Sign Up' : 'Login',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: GlassContainer(
                            borderRadius: 999,
                            blurSigma: 16,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            child: RichText(
                              text: TextSpan(
                                style: TextStyle(fontSize: 11.5, color: subColor),
                                children: [
                                  const TextSpan(text: 'Created by '),
                                  TextSpan(
                                    text: 'Anil Kumar L',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? const Color(0xFFA5B4FC)
                                          : const Color(0xFF3730A3),
                                    ),
                                  ),
                                  const TextSpan(text: '  •  '),
                                  TextSpan(
                                    text: '@the_pri_me',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? const Color(0xFFF472B6)
                                          : const Color(0xFFDB2777),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
