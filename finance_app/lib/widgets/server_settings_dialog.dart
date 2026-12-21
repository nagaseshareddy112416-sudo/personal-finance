import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import '../utils/theme.dart';

class ServerSettingsDialog extends StatefulWidget {
  const ServerSettingsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const ServerSettingsDialog(),
    );
  }

  @override
  State<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<ServerSettingsDialog> {
  late TextEditingController _urlController;
  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  final List<Map<String, String>> _presets = [
    {
      'label': 'Cloudflare Tunnel (Internet / 4G / 5G)',
      'url': 'https://consequence-stream-titten-records.trycloudflare.com/api',
      'hint': 'Cloudflare Tunnel (Works anywhere)',
    },
    {
      'label': 'Host PC Wi-Fi (Same Wi-Fi)',
      'url': 'http://10.246.240.132:5000/api',
      'hint': 'Direct Local IP (10.246.240.132:5000)',
    },
    {
      'label': 'Android Emulator',
      'url': 'http://10.0.2.2:5000/api',
      'hint': 'For Android Studio emulator on PC',
    },
    {
      'label': 'Localhost',
      'url': 'http://localhost:5000/api',
      'hint': 'For desktop / web / adb reverse',
    },
  ];

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ApiService().baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    try {
      final healthUri = Uri.parse(url.endsWith('/api') ? '$url/health' : '$url/api/health');
      final res = await http.get(healthUri).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        setState(() {
          _testSuccess = true;
          _testResult = 'Connected! Backend & SQL Server are reachable.';
        });
      } else {
        setState(() {
          _testSuccess = false;
          _testResult = 'Server returned HTTP ${res.statusCode}.';
        });
      }
    } catch (e) {
      setState(() {
        _testSuccess = false;
        _testResult = 'Connection failed. Verify phone & PC are on the same Wi-Fi network.';
      });
    } finally {
      setState(() {
        _isTesting = false;
      });
    }
  }

  Future<void> _save() async {
    var url = _urlController.text.trim();
    if (url.isEmpty) return;

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    if (!url.endsWith('/api')) {
      url = '$url/api';
    }

    await ApiService().saveBaseUrl(url);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server URL set to $url'),
          backgroundColor: AppTheme.primaryGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.wifi_tethering_rounded, color: AppTheme.primaryGreen, size: 24),
          SizedBox(width: 10),
          Text('Backend Server URL', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specify the ASP.NET Core API address. If testing on a physical phone, use your PC local Wi-Fi IP.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),

            // Text input
            TextFormField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'API Base URL',
                hintText: 'http://10.246.240.102:5000/api',
                prefixIcon: Icon(Icons.link, color: AppTheme.textMuted),
              ),
            ),
            const SizedBox(height: 12),

            // Quick Presets
            const Text('Presets:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _presets.map((p) {
                final isCurrent = _urlController.text.trim() == p['url'];
                return ActionChip(
                  label: Text(p['label']!, style: const TextStyle(fontSize: 11)),
                  backgroundColor: isCurrent ? AppTheme.accentGreen : AppTheme.surfaceGrey,
                  side: isCurrent ? const BorderSide(color: AppTheme.primaryGreen) : BorderSide.none,
                  onPressed: () {
                    setState(() {
                      _urlController.text = p['url']!;
                      _testResult = null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Test button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: _isTesting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryGreen),
                      )
                    : const Icon(Icons.network_check_rounded, size: 18),
                label: Text(_isTesting ? 'Testing connection...' : 'Test Connection'),
                onPressed: _isTesting ? null : _testConnection,
              ),
            ),

            if (_testResult != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _testSuccess ? AppTheme.accentGreen : AppTheme.dangerRedLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _testSuccess ? AppTheme.primaryGreen : AppTheme.dangerRed,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _testSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                      size: 16,
                      color: _testSuccess ? AppTheme.primaryGreenDark : AppTheme.dangerRed,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _testResult!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _testSuccess ? AppTheme.primaryGreenDark : AppTheme.dangerRed,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save & Apply'),
        ),
      ],
    );
  }
}

