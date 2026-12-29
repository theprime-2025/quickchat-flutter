import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/glass_surface.dart';

/// Combined Login and Sign Up screen supporting Username, Phone Number, Email,
/// and optional Instagram handle linking with vibrant iOS Liquid Glass styling.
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
  final _instagramController = TextEditingController();

  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _showInstagramField = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    _instagramController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    if (_isLoading) return;
    setState(() {
      _isLoginMode = !_isLoginMode;
    });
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
    if (cleaned.contains('@') && !cleaned.startsWith('@')) {
      return cleaned;
    }

    // Lookup by @username or phone number in Firestore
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

  Future<void> _connectInstagramDialog() async {
    final controller = TextEditingController(
      text: _instagramController.text.trim(),
    );

    final handle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.camera_alt_outlined, color: Color(0xFFDD2A7B)),
            SizedBox(width: 8),
            Text('Connect Instagram'),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Instagram Username',
            hintText: 'e.g. anilkumar.dev',
            prefixText: '@',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          if (controller.text.trim().isNotEmpty)
            TextButton(
              onPressed: () async {
                final clean = controller.text.trim().replaceFirst(
                  RegExp(r'^@+'),
                  '',
                );
                await launchUrl(
                  Uri.parse('https://instagram.com/$clean'),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: const Text('Open Profile'),
            ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              controller.text.trim().replaceFirst(RegExp(r'^@+'), ''),
            ),
            child: const Text('Save Handle'),
          ),
        ],
      ),
    );

    if (handle != null && mounted) {
      setState(() {
        _instagramController.text = handle;
        _showInstagramField = handle.isNotEmpty;
      });
      if (handle.isNotEmpty) {
        _showSnack('Instagram @$handle linked to your QuickChat profile.');
      }
    }
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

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
    final instagram = _instagramController.text
        .trim()
        .replaceFirst(RegExp(r'^@+'), '');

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
                'instagramHandle': instagram,
                'createdAt': FieldValue.serverTimestamp(),
              });
        }
      }
    } on FirebaseAuthException catch (e) {
      _showSnack(_mapAuthError(e), isError: true);
    } catch (_) {
      _showSnack('Something went wrong. Please try again.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final linkedIg = _instagramController.text.trim();

    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: GlassContainer(
                        borderRadius: 26,
                        blurSigma: 22,
                        padding: const EdgeInsets.all(16),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xD9FFFFFF),
                            Color(0x99C7D2FE),
                            Color(0x88FBCFE8),
                          ],
                        ),
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
                          ).createShader(bounds),
                          child: const Icon(
                            Icons.chat_bubble_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'QuickChat',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isLoginMode
                          ? 'Sign in with Email, @username, or Phone Number'
                          : 'Create your profile, link Instagram & get a QR ID',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF334155),
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    GlassContainer(
                      borderRadius: 28,
                      blurSigma: 26,
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isLoginMode ? 'Welcome Back' : 'Create Account',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E1B4B),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (!_isLoginMode) ...[
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                enabled: !_isLoading,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your full name.';
                                  }
                                  if (value.trim().length < 2) {
                                    return 'Name must be at least 2 characters.';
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
                                  hintText: 'anilkumar_dev',
                                  prefixIcon: Icon(Icons.alternate_email),
                                ),
                                validator: (value) {
                                  final clean = (value ?? '')
                                      .trim()
                                      .replaceFirst(RegExp(r'^@+'), '');
                                  if (clean.length < 3) {
                                    return 'Username must be at least 3 characters.';
                                  }
                                  if (!RegExp(r'^[a-zA-Z0-9._]+$')
                                      .hasMatch(clean)) {
                                    return 'Use letters, numbers, dots, or underscores.';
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
                                  hintText: '+91 98765 43210',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                                validator: (value) {
                                  final digits = (value ?? '')
                                      .replaceAll(RegExp(r'\D'), '');
                                  if (digits.length < 10) {
                                    return 'Enter a valid phone number (10+ digits).';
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
                                final text = value?.trim() ?? '';
                                if (text.isEmpty) {
                                  return _isLoginMode
                                      ? 'Enter your email, username, or phone.'
                                      : 'Please enter your email address.';
                                }
                                if (!_isLoginMode) {
                                  final emailRegex = RegExp(
                                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                  );
                                  if (!emailRegex.hasMatch(text)) {
                                    return 'Please enter a valid email address.';
                                  }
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
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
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
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your password.';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters.';
                                }
                                return null;
                              },
                            ),
                            if (_showInstagramField && !_isLoginMode) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _instagramController,
                                autocorrect: false,
                                enabled: !_isLoading,
                                decoration: const InputDecoration(
                                  labelText: 'Instagram Handle (linked)',
                                  prefixIcon: Icon(
                                    Icons.camera_alt_outlined,
                                    color: Color(0xFFDD2A7B),
                                  ),
                                  prefixText: '@',
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF4F46E5),
                                    Color(0xFF7C3AED),
                                    Color(0xFF06B6D4),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF4F46E5)
                                        .withValues(alpha: 0.34),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                onPressed: _isLoading ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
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
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Link Instagram Handle button
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFF58529),
                                    Color(0xFFDD2A7B),
                                    Color(0xFF8134AF),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFDD2A7B)
                                        .withValues(alpha: 0.25),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: TextButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : _connectInstagramDialog,
                                icon: const Icon(
                                  Icons.camera_alt_outlined,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                label: Text(
                                  linkedIg.isNotEmpty
                                      ? 'Instagram Linked: @$linkedIg'
                                      : 'Connect Instagram Profile',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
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
                        blurSigma: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isLoginMode
                                  ? "Don't have an account?"
                                  : 'Already have an account?',
                              style: const TextStyle(
                                color: Color(0xFF334155),
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: _isLoading ? null : _toggleMode,
                              child: Text(_isLoginMode ? 'Sign Up' : 'Login'),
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
