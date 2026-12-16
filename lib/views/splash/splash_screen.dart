import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../auth/login_screen.dart';
import '../home/home_screen.dart';

// SPLASH PAGE
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _logoFade;
  late final CurvedAnimation _logoScale;
  late final CurvedAnimation _titleFade;
  late final CurvedAnimation _accentFade;
  late final CurvedAnimation _taglineFade;

  bool _introPlayed = false;
  bool _isChecking = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2300),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.34, curve: Curves.easeOut),
    );
    _logoScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.52, curve: Curves.easeOutCubic),
    );
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.30, 0.58, curve: Curves.easeOut),
    );
    _accentFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.42, 0.68, curve: Curves.easeOut),
    );
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 0.88, curve: Curves.easeOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verifySession();
    });
  }

  // CHECK SESSION AND PLAY THE ONE-TIME INTRO IN PARALLEL.
  Future<void> _verifySession() async {
    if (!mounted || _isChecking || _hasNavigated) return;
    _isChecking = true;

    final authViewModel = context.read<AuthViewModel>();
    await Future.wait<void>([authViewModel.checkSession(), _playIntroOnce()]);

    if (!mounted) return;
    _isChecking = false;

    if (authViewModel.status == AuthStatus.authenticated) {
      _navigateTo(const HomeScreen());
    } else if (authViewModel.status == AuthStatus.unauthenticated) {
      _navigateTo(const LoginScreen());
    }
  }

  Future<void> _playIntroOnce() async {
    if (_introPlayed) return;
    await _controller.forward();
    _introPlayed = true;
  }

  void _navigateTo(Widget destination) {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
  }

  @override
  void dispose() {
    _logoFade.dispose();
    _logoScale.dispose();
    _titleFade.dispose();
    _accentFade.dispose();
    _taglineFade.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Consumer<AuthViewModel>(
                builder: (context, authViewModel, _) {
                  final isNetworkError =
                      authViewModel.status == AuthStatus.networkError;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final logoWidth = constraints.maxWidth < 340
                              ? constraints.maxWidth * 0.9
                              : 340.0;
                          return ScaleTransition(
                            scale: Tween<double>(
                              begin: 0.88,
                              end: 1,
                            ).animate(_logoScale),
                            child: FadeTransition(
                              opacity: _logoFade,
                              child: SizedBox(
                                width: logoWidth,
                                child: AspectRatio(
                                  aspectRatio: 3,
                                  child: Image.asset(
                                    'assets/branding/logo_puja.png',
                                    fit: BoxFit.contain,
                                    semanticLabel: 'Logo PUJA ELEKTRONIK',
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 28),
                      FadeTransition(
                        opacity: _titleFade,
                        child: Text(
                          'PUJA ELEKTRONIK',
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeTransition(
                        opacity: _accentFade,
                        child: Container(
                          width: 52,
                          height: 3,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeTransition(
                        opacity: _taglineFade,
                        child: Text(
                          'Solusi Elektronik untuk Kebutuhan Anda',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 38),
                      if (isNetworkError) ...[
                        ErrorBanner(
                          message:
                              authViewModel.errorMessage ??
                              'Koneksi bermasalah saat memeriksa sesi.',
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isChecking ? null : _verifySession,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Coba Lagi'),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Memeriksa sesi login...',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
