import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../admin/admin_dashboard_screen.dart';
import '../customer/home_screen.dart';

class SplashScreen extends StatefulWidget {
  final AppServices services;

  const SplashScreen({super.key, required this.services});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    final token = await widget.services.authRepository.getSavedToken();
    if (token != null && token.isNotEmpty) {
      try {
        final user = await widget.services.authRepository.me();
        await widget.services.syncSession(user);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => user.isAdmin
                ? AdminDashboardScreen(
                    repository: widget.services.adminRepository,
                    services: widget.services,
                  )
                : HomeScreen(services: widget.services),
          ),
        );
        return;
      } catch (_) {}
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomeScreen(services: widget.services)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 230, maxHeight: 230),
                child: Image.asset(
                  'assets/images/scaleverse_logo_white.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primaryAccent, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.change_history_rounded,
                      color: AppColors.primaryAccent,
                      size: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                AppConfig.tagline,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 32),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primaryAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
