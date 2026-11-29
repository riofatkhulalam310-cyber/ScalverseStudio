import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/responsive.dart';

class FloatingWhatsAppButton extends StatelessWidget {
  final String? customMessage;

  const FloatingWhatsAppButton({super.key, this.customMessage});

  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = AppConfig.whatsappUri(customMessage: customMessage);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open WhatsApp. Please contact +62 851-9825-7690.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const whatsappGreen = Color(0xFF16A34A);
    if (Responsive.isMobile(context)) {
      return FloatingActionButton(
        onPressed: () => _openWhatsApp(context),
        backgroundColor: whatsappGreen,
        foregroundColor: Colors.white,
        tooltip: 'WhatsApp Customer Support',
        child: const Icon(Icons.chat_bubble_outline),
      );
    }

    return FloatingActionButton.extended(
      onPressed: () => _openWhatsApp(context),
      backgroundColor: whatsappGreen,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.chat_bubble_outline),
      label: const Text('WhatsApp CS'),
    );
  }
}
