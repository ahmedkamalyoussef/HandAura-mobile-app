import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/api_service.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final String returnUrl;
  const LoginScreen({super.key, required this.returnUrl});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: '374544332234-8gjo6ikhetur8pjb3aohgkfj5sejo4fk.apps.googleusercontent.com',
  );
  
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) return;
    
    setState(() => _isLoading = true);
    final result = await ApiService.login(email, pass);
    if (mounted) setState(() => _isLoading = false);
    
    if (result['success'] == true) {
      if (mounted) Navigator.of(context).pop(true);
    } else {
      _showError(result['message'] ?? 'Login failed.');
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
                const Text('HandAura', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, fontFamily: 'Cormorant Garamond', color: Color(0xFF3E2723))),
                const SizedBox(height: 12),
                const Text('Welcome Back.', style: TextStyle(fontSize: 28, fontFamily: 'Cormorant Garamond', color: Color(0xFF3E2723))),
                const SizedBox(height: 8),
                const Text('Please sign in to continue.', style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 48),
                
                TextField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder(), fillColor: Colors.white, filled: true),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passCtrl,
                  decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder(), fillColor: Colors.white, filled: true),
                  obscureText: true,
                ),
                const SizedBox(height: 24),
                
                if (_isLoading)
                  const CircularProgressIndicator(color: Color(0xFF3E2723))
                else ...[
                  ElevatedButton(
                    onPressed: _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3E2723),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text('Sign In', style: TextStyle(fontSize: 16)),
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
                        const Text('Continue with Google', style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => RegisterScreen(returnUrl: widget.returnUrl)),
                      );
                      if (result == true) {
                        if (mounted) Navigator.of(context).pop(true);
                      }
                    },
                    child: const Text('New to HandAura? Create an account', style: TextStyle(color: Color(0xFF3E2723), decoration: TextDecoration.underline)),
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
