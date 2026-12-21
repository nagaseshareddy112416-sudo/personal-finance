import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class ImportedReportsScreen extends StatefulWidget {
  const ImportedReportsScreen({super.key});

  @override
  State<ImportedReportsScreen> createState() => _ImportedReportsScreenState();
}

class _ImportedReportsScreenState extends State<ImportedReportsScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _reportData;

  @override
  void initState() {
    super.initState();
    _fetchReport();
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _api.getStatementImportReports();
      setState(() {
        _reportData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);

    final totalBatches = _reportData?['totalBatches'] as int? ?? 0;
    final totalTransactions = _reportData?['totalTransactions'] as int? ?? 0;
    final totalAutoCategorized = _reportData?['totalAutoCategorized'] as int? ?? 0;
    final totalDuplicatesPrevented = _reportData?['totalDuplicatesPrevented'] as int? ?? 0;

    final topMerchants = (_reportData?['topMerchants'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final categoryBreakdown = (_reportData?['categoryBreakdown'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

    final autoRate = totalTransactions > 0
        ? ((totalAutoCategorized / totalTransactions) * 100).toStringAsFixed(1)
        : '0.0';

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('Import Analytics & Reports'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.gold))
          : RefreshIndicator(
              color: AppTheme.gold,
              onRefresh: _fetchReport,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.dangerRed),
                        ),
                        child: Text(_errorMessage!, style: const TextStyle(color: AppTheme.dangerRed)),
                      ),

                    // Top Banner Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.goldButtonShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Extraction & Categorization Accuracy',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF451A03),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF047857),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$autoRate% Automated',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '$totalTransactions Transactions',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E1B4B),
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Processed seamlessly across $totalBatches bank statements',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF78350F),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 4 Stat Cards in 2x2 Grid
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            isDark: isDark,
                            label: 'Total Batches',
                            value: '$totalBatches',
                            icon: Icons.description_rounded,
                            color: AppTheme.infoBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            isDark: isDark,
                            label: 'Categorized',
                            value: '$totalAutoCategorized',
                            icon: Icons.auto_awesome_rounded,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            isDark: isDark,
                            label: 'Duplicates Stopped',
                            value: '$totalDuplicatesPrevented',
                            icon: Icons.shield_rounded,
                            color: AppTheme.gold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            isDark: isDark,
                            label: 'Success Rate',
                            value: '$autoRate%',
                            icon: Icons.check_circle_rounded,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Top Merchants Section
                    Text(
                      'Top Extracted Merchants',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.getTextPrimaryColor(isDark),
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (topMerchants.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.getCardColor(isDark),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.getBorderColor(isDark)),
                        ),
                        child: Center(
                          child: Text(
                            'No merchant transactions recorded yet.',
                            style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark), fontSize: 13),
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.getCardColor(isDark),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppTheme.getBorderColor(isDark)),
                          boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                        ),
                        child: Column(
                          children: topMerchants.take(6).map((m) {
                            final name = m['merchant'] as String? ?? 'Unknown';
                            final count = m['count'] as int? ?? 0;
                            final amount = (m['totalAmount'] as num?)?.toDouble() ?? 0.0;

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppTheme.gold.withValues(alpha: 0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.storefront_rounded, color: AppTheme.gold, size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.getTextPrimaryColor(isDark),
                                          ),
                                        ),
                                        Text(
                                          '$count transactions',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.getTextSecondaryColor(isDark),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.format(amount),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.getTextPrimaryColor(isDark),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 24),

                    // Category Breakdown Section
                    Text(
                      'Category Distribution',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.getTextPrimaryColor(isDark),
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (categoryBreakdown.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.getCardColor(isDark),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.getBorderColor(isDark)),
                        ),
                        child: Center(
                          child: Text(
                            'No category data available yet.',
                            style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark), fontSize: 13),
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.getCardColor(isDark),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppTheme.getBorderColor(isDark)),
                          boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                        ),
                        child: Column(
                          children: categoryBreakdown.map((cat) {
                            final categoryName = cat['category'] as String? ?? 'General';
                            final count = cat['count'] as int? ?? 0;
                            final amount = (cat['totalAmount'] as num?)?.toDouble() ?? 0.0;
                            final maxAmount = categoryBreakdown
                                .map((c) => (c['totalAmount'] as num?)?.toDouble() ?? 0.0)
                                .fold(0.0, (m, v) => v > m ? v : m);
                            final percent = maxAmount > 0 ? (amount / maxAmount).clamp(0.0, 1.0) : 0.0;

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        categoryName,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.getTextPrimaryColor(isDark),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            CurrencyFormatter.format(amount),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.getTextPrimaryColor(isDark),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '($count)',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.getTextSecondaryColor(isDark),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: percent,
                                      minHeight: 6,
                                      backgroundColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildMetricCard({
    required bool isDark,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.getBorderColor(isDark)),
        boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.getTextSecondaryColor(isDark)),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.getTextPrimaryColor(isDark)),
          ),
        ],
      ),
    );
  }
}
