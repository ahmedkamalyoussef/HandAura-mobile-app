import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class OtpScreen extends StatefulWidget {
  final String email;
  final String returnUrl;
  
  const OtpScreen({super.key, required this.email, required this.returnUrl});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otpCtrl = TextEditingController();
  bool _isLoading = false;

  Future<void> _handleVerify() async {
    final otp = _otpCtrl.text.trim();
    if (otp.isEmpty) return;
    
    setState(() => _isLoading = true);
    final result = await ApiService.verifyOtp(widget.email, otp);
    if (mounted) setState(() => _isLoading = false);
    
    if (result['success'] == true) {
      if (mounted) {
        // Since verifyOtp doesn't return a token in this backend design (it just verifies),
        // we redirect them to LoginScreen to actually sign in.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification successful. Please sign in.')),
        );
        final loginResult = await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LoginScreen(returnUrl: widget.returnUrl)),
        );
        if (loginResult == true) {
          if (mounted) Navigator.of(context).pop(true);
        }
      }
    } else {
      _showError(result['message'] ?? 'Verification failed.');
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
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.mark_email_read_outlined, size: 64, color: Color(0xFF3E2723)),
                const SizedBox(height: 24),
                const Text('Verify Your Email', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, fontFamily: 'Cormorant Garamond', color: Color(0xFF3E2723))),
                const SizedBox(height: 12),
                Text('We sent a verification code to \n\${widget.email}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 48),
                
                TextField(
                  controller: _otpCtrl,
                  decoration: const InputDecoration(labelText: 'Enter 6-digit OTP', border: OutlineInputBorder(), fillColor: Colors.white, filled: true),
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, letterSpacing: 8),
                  maxLength: 6,
                ),
                const SizedBox(height: 24),
                
                if (_isLoading)
                  const CircularProgressIndicator(color: Color(0xFF3E2723))
                else
                  ElevatedButton(
                    onPressed: _handleVerify,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3E2723),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text('Verify Account', style: TextStyle(fontSize: 16)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
