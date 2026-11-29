import 'package:flutter/material.dart';
import '../../../core/services/app_services.dart';
import 'admin/admin_dashboard_screen.dart';
import 'customer/home_screen.dart';

class HomePlaceholderScreen extends StatelessWidget {
  final AppServices services;

  const HomePlaceholderScreen({
    super.key,
    required this.services,
  });

  @override
  Widget build(BuildContext context) {
    if (services.isAdmin) {
      return AdminDashboardScreen(
        repository: services.adminRepository,
        services: services,
      );
    }
    return HomeScreen(services: services);
  }
}
