import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shared helper for opening external article URLs reliably across Android/iOS.
class UrlLauncherHelper {
  UrlLauncherHelper._();

  /// Opens [rawUrl] in an external browser, falling back to platform default
  /// (e.g., Custom Tabs) if an external browser activity cannot be resolved.
  static Future<void> openArticleUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      _showError(context, 'Invalid article URL.');
      return;
    }

    try {
      final launchedExternal = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedExternal) return;

      final launchedFallback = await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
      );
      if (!launchedFallback && context.mounted) {
        _showError(context, 'Could not open article link.');
      }
    } catch (_) {
      if (context.mounted) {
        _showError(context, 'Could not open article link.');
      }
    }
  }

  static void _showError(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
