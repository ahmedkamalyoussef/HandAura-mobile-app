import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String returnUrl;
  const RegisterScreen({super.key, required this.returnUrl});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: '374544332234-8gjo6ikhetur8pjb3aohgkfj5sejo4fk.apps.googleusercontent.com',
  );
  
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  String _role = 'Buyer';
  bool _isLoading = false;

  Future<void> _handleRegister() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final confirmPass = _confirmPassCtrl.text;
    
    if (name.isEmpty || email.isEmpty || pass.isEmpty || confirmPass.isEmpty) {
      _showError('Please fill all required fields.');
      return;
    }
    if (pass != confirmPass) {
      _showError('Passwords do not match.');
      return;
    }
    
    setState(() => _isLoading = true);
    final result = await ApiService.register(
      name: name,
      email: email,
      password: pass,
      confirmPassword: confirmPass,
      role: _role,
    );
    if (mounted) setState(() => _isLoading = false);
    
    if (result['success'] == true) {
      if (mounted) {
        // Navigate to OTP screen
        final otpResult = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OtpScreen(email: email, returnUrl: widget.returnUrl),
          ),
        );
        if (otpResult == true) {
          if (mounted) Navigator.of(context).pop(true);
        }
      }
    } else {
      _showError(result['message'] ?? 'Registration failed.');
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      // Force account picker by signing out first
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account != null) {
        final auth = await account.authentication;
        if (auth.idToken != null) {
          final success = await ApiService.googleLogin(auth.idToken!);
          if (success && mounted) {
            Navigator.of(context).pop(true);
            return;
          } else {
            _showError('Backend authentication failed.');
          }
        }
      }
    } catch (error) {
      _showError('Google Sign-In failed.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE4),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF3E2723)),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Join HandAura', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, fontFamily: 'Cormorant Garamond', color: Color(0xFF3E2723))),
                const SizedBox(height: 12),
                const Text('Start your artisan journey today.', style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 32),
                
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name *', border: OutlineInputBorder(), fillColor: Colors.white, filled: true)),
                const SizedBox(height: 16),
                TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email *', border: OutlineInputBorder(), fillColor: Colors.white, filled: true), keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 16),
                TextField(controller: _passCtrl, decoration: const InputDecoration(labelText: 'Password *', border: OutlineInputBorder(), fillColor: Colors.white, filled: true), obscureText: true),
                const SizedBox(height: 16),
                TextField(controller: _confirmPassCtrl, decoration: const InputDecoration(labelText: 'Confirm Password *', border: OutlineInputBorder(), fillColor: Colors.white, filled: true), obscureText: true),
                const SizedBox(height: 32),
                
                if (_isLoading)
                  const CircularProgressIndicator(color: Color(0xFF3E2723))
                else ...[
                  ElevatedButton(
                    onPressed: _handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3E2723),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text('Create Account', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _handleGoogleSignIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.network('https://developers.google.com/identity/images/g-logo.png', height: 24),
                        const SizedBox(width: 12),
                        const Text('Sign Up with Google', style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => LoginScreen(returnUrl: widget.returnUrl)),
                      );
                      if (result == true) {
                        if (mounted) Navigator.of(context).pop(true);
                      }
                    },
                    child: const Text('Already have an account? Sign in', style: TextStyle(color: Color(0xFF3E2723), decoration: TextDecoration.underline)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
