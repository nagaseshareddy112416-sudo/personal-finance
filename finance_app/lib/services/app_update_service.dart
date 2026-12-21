import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../config/supabase_config.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import 'api_service.dart';

class AppUpdateService {
  static bool _checkedThisSession = false;

  /// Checks Supabase (or backend fallback) for a newer Android APK release.
  /// If [manual] is true, shows feedback even when already up-to-date.
  static Future<void> checkForUpdate(BuildContext context, {bool manual = false}) async {
    if (!Platform.isAndroid) return;
    if (!manual && _checkedThisSession) return;
    _checkedThisSession = true;

    try {
      final info = await PackageInfo.fromPlatform();
      final currentBuildNumber = int.tryParse(info.buildNumber) ?? 1;

      final release = await _fetchLatestRelease();
      if (release == null || release['hasRelease'] != true) {
        if (manual && context.mounted) {
          _showUpToDateSnackBar(context, info.version);
        }
        return;
      }

      final latestCode = (release['versionCode'] as num?)?.toInt() ?? 0;
      final latestName = release['versionName'] as String? ?? '1.0.0';
      final apkUrl = release['apkUrl'] as String? ?? '';
      final notes = release['releaseNotes'] as String? ?? '';
      final isMandatory = release['isMandatory'] as bool? ?? false;

      if (latestCode > currentBuildNumber && apkUrl.isNotEmpty) {
        if (context.mounted) {
          await showDialog<void>(
            context: context,
            barrierDismissible: !isMandatory,
            builder: (_) => _AppUpdateDialog(
              versionName: latestName,
              releaseNotes: notes,
              apkUrl: apkUrl,
              isMandatory: isMandatory,
            ),
          );
        }
      } else if (manual && context.mounted) {
        _showUpToDateSnackBar(context, info.version);
      }
    } catch (_) {
      if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to check for updates right now.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Queries Supabase REST API directly first (24/7), falling back to FinanceApi.
  static Future<Map<String, dynamic>?> _fetchLatestRelease() async {
    if (SupabaseConfig.isConfigured) {
      try {
        final uri = Uri.parse(
          '${SupabaseConfig.supabaseUrl}/rest/v1/app_releases?select=*&order=version_code.desc&limit=1',
        );
        final headers = <String, String>{
          'apikey': SupabaseConfig.supabaseAnonKey,
        };
        if (SupabaseConfig.supabaseAnonKey.startsWith('eyJ')) {
          headers['Authorization'] = 'Bearer ${SupabaseConfig.supabaseAnonKey}';
        }
        final res = await http.get(
          uri,
          headers: headers,
        ).timeout(const Duration(seconds: 6));

        if (res.statusCode == 200) {
          final list = jsonDecode(res.body) as List<dynamic>;
          if (list.isNotEmpty) {
            final row = list.first as Map<String, dynamic>;
            return {
              'hasRelease': true,
              'versionCode': row['version_code'],
              'versionName': row['version_name'],
              'apkUrl': row['apk_url'],
              'releaseNotes': row['release_notes'] ?? '',
              'isMandatory': row['is_mandatory'] ?? false,
            };
          }
          return {'hasRelease': false};
        }
      } catch (_) {}
    }

    return await ApiService().getLatestAppRelease();
  }

  static void _showUpToDateSnackBar(BuildContext context, String version) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('You are on the latest version (v$version).'),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _AppUpdateDialog extends StatefulWidget {
  final String versionName;
  final String releaseNotes;
  final String apkUrl;
  final bool isMandatory;

  const _AppUpdateDialog({
    required this.versionName,
    required this.releaseNotes,
    required this.apkUrl,
    required this.isMandatory,
  });

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _error;

  Future<void> _downloadAndInstall() async {
    setState(() {
      _isDownloading = true;
      _progress = 0.0;
      _error = null;
    });

    try {
      final dir = await getTemporaryDirectory();
      final savePath = '${dir.path}/MoneyWise-v${widget.versionName}.apk';

      await Dio().download(
        widget.apkUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total > 0 && mounted) {
            setState(() {
              _progress = received / total;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }

      final result = await OpenFilex.open(
        savePath,
        type: 'application/vnd.android.package-archive',
      );

      if (result.type != ResultType.done && mounted) {
        setState(() {
          _error = 'Could not open installer: ${result.message}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = 'Download failed. Please check your connection and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final cardColor = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);

    return PopScope(
      canPop: !widget.isMandatory && !_isDownloading,
      child: AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppTheme.gold.withValues(alpha: 0.4)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.system_update_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update Available',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
                  ),
                  Text(
                    'MoneyWise v${widget.versionName}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.gold),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.releaseNotes.isNotEmpty) ...[
              Text(
                "What's New:",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                widget.releaseNotes,
                style: TextStyle(fontSize: 13, height: 1.4, color: textSecondary),
              ),
              const SizedBox(height: 16),
            ] else ...[
              Text(
                'A new version of MoneyWise is ready to install with improvements and bug fixes.',
                style: TextStyle(fontSize: 13, height: 1.4, color: textSecondary),
              ),
              const SizedBox(height: 16),
            ],
            if (_isDownloading) ...[
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                backgroundColor: AppTheme.gold.withValues(alpha: 0.2),
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold),
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 8),
              Text(
                _progress > 0
                    ? 'Downloading update... ${(_progress * 100).toStringAsFixed(0)}%'
                    : 'Starting download...',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(fontSize: 12, color: AppTheme.dangerRed, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
        actions: [
          if (!widget.isMandatory && !_isDownloading)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Later', style: TextStyle(color: textSecondary)),
            ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isDownloading ? null : _downloadAndInstall,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _isDownloading ? 'Downloading...' : 'Update Now',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
