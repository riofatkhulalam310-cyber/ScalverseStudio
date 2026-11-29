import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';

class StudioArtworkBox extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  const StudioArtworkBox({
    super.key,
    this.imageUrl,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.auto_awesome_mosaic_outlined,
  });

  String? _localAssetPath(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('/images/scaleverse/')) {
      final fileName = url.split('/').last;
      return 'assets/images/$fileName';
    }
    return null;
  }

  String? _resolvedNetworkUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    if (url.startsWith('/')) {
      final baseRoot = AppConfig.apiBaseUrl.replaceFirst('/api/v1', '');
      return '$baseRoot$url';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final asset = _localAssetPath(imageUrl);
    final networkUrl = _resolvedNetworkUrl(imageUrl);

    Widget child;
    if (asset != null) {
      child = Image.asset(
        asset,
        fit: fit,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else if (networkUrl != null) {
      child = Image.network(
        networkUrl,
        fit: fit,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else {
      child = _fallback();
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _fallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF151820), Color(0xFF0B0D11)],
        ),
      ),
      child: Center(
        child: Icon(
          fallbackIcon,
          color: AppColors.textSecondary.withValues(alpha: 0.45),
          size: 36,
        ),
      ),
    );
  }
}
