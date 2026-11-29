import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import 'scaleverse_wordmark.dart';

class ScaleverseFooter extends StatelessWidget {
  final VoidCallback onShopTap;
  final VoidCallback onRentalsTap;
  final VoidCallback onPackagesTap;

  const ScaleverseFooter({
    super.key,
    required this.onShopTap,
    required this.onRentalsTap,
    required this.onPackagesTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 820;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF060709),
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: EdgeInsets.fromLTRB(
        isWide ? 48 : 18,
        36,
        isWide ? 48 : 18,
        isWide ? 40 : 88,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _brandColumn()),
                const SizedBox(width: 32),
                Expanded(flex: 2, child: _servicesColumn()),
                const SizedBox(width: 32),
                Expanded(flex: 2, child: _supportColumn(context)),
              ],
            )
          else ...[
            _brandColumn(),
            const SizedBox(height: 24),
            _servicesColumn(),
            const SizedBox(height: 24),
            _supportColumn(context),
          ],
          const Divider(height: 36, color: AppColors.borderSubtle),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            children: const [
              Text(
                '© 2026 ScaleVerse Studio. Collect Your Universe.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              Text(
                'Authentic Collectibles • Miniature Rental • Diorama Bundles',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _brandColumn() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ScaleverseWordmark(),
        SizedBox(height: 14),
        Text(
          'Your ultimate destination for authentic anime figures, precision diecast, custom miniature dioramas, and collector showcase rentals across Indonesia.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.6),
        ),
      ],
    );
  }

  Widget _servicesColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SERVICES',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 14),
        _FooterLink(label: 'Figure & Collectible Shop', onTap: onShopTap),
        _FooterLink(label: 'Miniature Rental Studio', onTap: onRentalsTap),
        _FooterLink(label: 'Diorama & Character Packages', onTap: onPackagesTap),
      ],
    );
  }

  Widget _supportColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CUSTOMER SERVICE',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'WhatsApp Concierge: ${AppConfig.whatsappDisplayPhone}',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            await launchUrl(AppConfig.whatsappUri(), mode: LaunchMode.externalApplication);
          },
          icon: const Icon(Icons.chat_bubble_outline, size: 16),
          label: const Text('Chat WhatsApp Support'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.borderSubtle),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }
}

class _FooterLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _FooterLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        child: Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ),
    );
  }
}
