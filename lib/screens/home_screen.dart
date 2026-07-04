import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  static const String _url = 'https://frontend-handmade-project-dpn3.vercel.app';
  final _storage = const FlutterSecureStorage();
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasError = false;
  double _loadingProgress = 0;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/114.0.0.0 Safari/537.36 HandAuraApp')
      ..setBackgroundColor(const Color(0xFFF5EDE4))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            setState(() => _loadingProgress = progress / 100.0);
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _hasError = false;
            });
          },
          onPageFinished: (String url) async {
            setState(() => _isLoading = false);
            
            // Retrieve session from secure storage
            final token = await _storage.read(key: 'token');
            final user = await _storage.read(key: 'user');
            final expiry = await _storage.read(key: 'expiry');
            
            final script = StringBuffer();
            
            // If authenticated, inject session
            if (token != null && user != null) {
              script.write('''
                if (!localStorage.getItem('token')) {
                  localStorage.setItem('token', '$token');
                  localStorage.setItem('user', '$user');
                  if ('$expiry' !== 'null') {
                    localStorage.setItem('expiry', '$expiry');
                  }
                  window.location.reload();
                }
              ''');
            } else {
               // Guest mode: ensure clean state
               script.write('''
                 localStorage.removeItem('token');
                 localStorage.removeItem('user');
                 localStorage.removeItem('expiry');
               ''');
            }
            
            // Interceptor: Catch SPA routing to /login or /register (e.g. AuthGuard or Header links)
            script.write('''
              if (!window.flutterInterceptorReady) {
                window.flutterInterceptorReady = true;
                
                function checkAndIntercept(url) {
                  if (url.includes('/login-api')) {
                    if (window.FlutterAuth) window.FlutterAuth.postMessage('logout_requested');
                    return true;
                  }
                  if (url.includes('/login') || url.includes('/register')) {
                    var returnUrl = window.location.pathname;
                    if (returnUrl.includes('/login') || returnUrl.includes('/register')) {
                      returnUrl = '/';
                    }
                    if (window.FlutterAuth) window.FlutterAuth.postMessage('auth_required:' + returnUrl);
                    return true; // Intercepted
                  }
                  return false;
                }

                // Intercept history.pushState
                var originalPushState = history.pushState;
                history.pushState = function(state, title, url) {
                  if (checkAndIntercept(url)) return;
                  originalPushState.apply(this, arguments);
                };
                
                // Also check if they are already on it (initial load)
                checkAndIntercept(window.location.pathname);
              }
            ''');
            
            await _controller.runJavaScript(script.toString());
            _fadeController.forward();
          },
          onWebResourceError: (WebResourceError error) {
            if (error.isForMainFrame ?? false) {
              setState(() {
                _hasError = true;
                _isLoading = false;
              });
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.contains('/login') || request.url.contains('/register')) {
               _navigateToNativeAuth('/');
               return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..addJavaScriptChannel(
        'FlutterAuth',
        onMessageReceived: (JavaScriptMessage message) async {
          if (message.message == 'logout_requested') {
            await _storage.deleteAll();
            try {
              await GoogleSignIn().signOut();
            } catch (e) {
              // Ignore if not signed in via Google
            }
            await _controller.runJavaScript('''
                 localStorage.clear();
                 sessionStorage.clear();
                 window.location.href = '/';
            ''');
          } else if (message.message.startsWith('auth_required:')) {
            final returnUrl = message.message.replaceFirst('auth_required:', '');
            _navigateToNativeAuth(returnUrl);
          }
        },
      )
      ..loadRequest(Uri.parse(_url));
  }

  void _navigateToNativeAuth(String returnUrl) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginScreen(returnUrl: returnUrl),
        fullscreenDialog: true,
      ),
    ).then((success) async {
      if (success == true) {
        // Auth succeeded, inject immediately into the active DOM and navigate
        final token = await _storage.read(key: 'token');
        final user = await _storage.read(key: 'user');
        final expiry = await _storage.read(key: 'expiry');
        
        await _controller.runJavaScript('''
          localStorage.setItem('token', '$token');
          localStorage.setItem('user', '$user');
          if ('$expiry' !== 'null') {
             localStorage.setItem('expiry', '$expiry');
          }
          window.location.href = '$returnUrl';
        ''');
      } else {
        // Auth cancelled/failed. 
        _controller.runJavaScript("window.location.href = '/';");
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return false;
    }
    return true;
  }

  void _reload() {
    setState(() {
      _hasError = false;
      _isLoading = true;
    });
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5EDE4),
        body: SafeArea(
          child: Stack(
            children: [
              if (!_hasError)
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: WebViewWidget(controller: _controller),
                ),
              if (_isLoading && !_hasError) _buildLoadingOverlay(),
              if (_hasError) _buildErrorScreen(),
              if (_isLoading && !_hasError)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: _loadingProgress > 0 ? _loadingProgress : null,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC4A882)),
                    minHeight: 3,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: const Color(0xFFF5EDE4),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFC4A882).withOpacity(0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/images/logo.jpg', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'HandAura',
              style: TextStyle(
                color: Color(0xFF5D4E37),
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Container(
      color: const Color(0xFFF5EDE4),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 50, color: Color(0xFF9E7B5A)),
              const SizedBox(height: 24),
              const Text(
                'Connection Error',
                style: TextStyle(color: Color(0xFF5D4E37), fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
