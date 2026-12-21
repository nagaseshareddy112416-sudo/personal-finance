import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/statement_import_batch.dart';
import '../providers/finance_provider.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import '../widgets/golden_waves_painter.dart';
import 'column_mapping_screen.dart';
import 'transaction_review_screen.dart';
import 'merchant_rules_screen.dart';
import 'imported_reports_screen.dart';

class SmartImportScreen extends StatefulWidget {
  const SmartImportScreen({super.key});

  @override
  State<SmartImportScreen> createState() => _SmartImportScreenState();
}

class _SmartImportScreenState extends State<SmartImportScreen> {
  final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatementImportProvider>().loadInitialData();
    });
  }

  Future<void> _pickAndUploadStatement() async {
    final provider = context.read<StatementImportProvider>();
    provider.clearError();

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx', 'xls', 'pdf', 'txt'],
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not read file data. Please try selecting the file again.'),
            backgroundColor: AppTheme.dangerRed,
          ),
        );
        return;
      }

      final mappingResult = await provider.uploadFile(
        bytes: bytes,
        fileName: file.name,
      );

      if (!mounted) return;

      if (provider.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage!),
            backgroundColor: AppTheme.dangerRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      if (mappingResult != null && mappingResult['needsColumnMapping'] == true) {
        // Navigate to column mapping screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ColumnMappingScreen(
              batchId: mappingResult['batchId'] as int,
              fileName: mappingResult['fileName'] as String,
              detectedHeaders: List<String>.from(mappingResult['detectedHeaders'] ?? []),
              sampleRows: (mappingResult['sampleRows'] as List<dynamic>? ?? [])
                  .map((r) => List<String>.from(r as List<dynamic>))
                  .toList(),
            ),
          ),
        );
      } else if (provider.currentBatch != null) {
        // Directly navigate to Transaction Review screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TransactionReviewScreen(batchId: provider.currentBatch!.batchId),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick file: $e'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final provider = context.watch<StatementImportProvider>();

    final bgColor = AppTheme.getBackgroundColor(isDark);
    final cardColor = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderColor = AppTheme.getBorderColor(isDark);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text('Smart Statement Import'),
        backgroundColor: isDark ? AppTheme.surfaceNavy : AppTheme.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded, color: AppTheme.gold),
            tooltip: 'Import Reports',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ImportedReportsScreen()),
              );
            },
          ),
        ],
      ),
      body: GoldenWaveBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Main Upload Drag-and-Drop / File Selection Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                decoration: BoxDecoration(
                  gradient: isDark
                      ? const LinearGradient(
                          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : const LinearGradient(
                          colors: [Colors.white, Color(0xFFF8FAFC)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.gold.withValues(alpha: 0.35), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.gold.withValues(alpha: 0.1),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.gold.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.cloud_upload_rounded, color: Colors.white, size: 34),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Upload Bank Statement',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Select your bank statement to automatically extract & categorize all transactions in seconds.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 18),

                    // Supported Formats Pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildFormatBadge('CSV', isDark),
                        _buildFormatBadge('Excel (.xlsx)', isDark),
                        _buildFormatBadge('PDF Statement', isDark),
                        _buildFormatBadge('Max 20MB', isDark, isInfo: true),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Upload Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: provider.isLoading ? null : _pickAndUploadStatement,
                        icon: provider.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: AppTheme.primaryNavyDark, strokeWidth: 2.5),
                              )
                            : const Icon(Icons.file_upload_outlined, color: AppTheme.primaryNavyDark),
                        label: Text(
                          provider.isLoading ? 'Processing Statement...' : 'Choose File from Device',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryNavyDark,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.gold,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. Quick Action Chips: Merchant Rules & Reports
              Row(
                children: [
                  Expanded(
                    child: _buildActionPill(
                      isDark: isDark,
                      icon: Icons.auto_awesome_rounded,
                      title: 'Merchant Rules',
                      subtitle: '${provider.userRules.length} learned rules',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const MerchantRulesScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildActionPill(
                      isDark: isDark,
                      icon: Icons.pie_chart_outline_rounded,
                      title: 'Smart Reports',
                      subtitle: 'Spending insights',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ImportedReportsScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 4. Import History Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Import History',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => provider.loadInitialData(),
                    icon: const Icon(Icons.refresh_rounded, size: 16, color: AppTheme.gold),
                    label: const Text('Refresh', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (provider.history.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.history_toggle_off_rounded, size: 40, color: textSecondary.withValues(alpha: 0.5)),
                        const SizedBox(height: 10),
                        Text(
                          'No statements imported yet.\nUpload your first bank statement above!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: textSecondary, fontSize: 13, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: provider.history.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final item = provider.history[i];
                    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(item.uploadedAt.toLocal());
                    final isComplete = item.status == 'Completed';

                    return Material(
                      color: cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: borderColor),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TransactionReviewScreen(batchId: item.batchId),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isComplete
                                          ? AppTheme.successGreen.withValues(alpha: 0.15)
                                          : AppTheme.gold.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      item.fileFormat == 'PDF'
                                          ? Icons.picture_as_pdf_rounded
                                          : Icons.table_chart_rounded,
                                      color: isComplete ? AppTheme.successGreen : AppTheme.gold,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.fileName,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: textPrimary,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.gold.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
                                              ),
                                              child: Text(
                                                item.bankName,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(dateStr, style: TextStyle(fontSize: 11, color: textSecondary)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isComplete
                                          ? AppTheme.successGreen.withValues(alpha: 0.15)
                                          : AppTheme.gold.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isComplete ? 'Imported' : 'Review',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: isComplete ? AppTheme.successGreen : AppTheme.gold,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: Icon(Icons.more_vert_rounded, size: 20, color: textSecondary),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    color: cardColor,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(color: borderColor),
                                    ),
                                    onSelected: (val) {
                                      if (val == 'delete') {
                                        _showDeleteDialog(context, item);
                                      } else if (val == 'review') {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => TransactionReviewScreen(batchId: item.batchId),
                                          ),
                                        );
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'review',
                                        child: Row(
                                          children: [
                                            Icon(Icons.visibility_outlined, size: 18, color: textPrimary),
                                            const SizedBox(width: 8),
                                            Text('View Transactions', style: TextStyle(fontSize: 13, color: textPrimary)),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.dangerRed),
                                            SizedBox(width: 8),
                                            Text('Delete Statement', style: TextStyle(fontSize: 13, color: AppTheme.dangerRed, fontWeight: FontWeight.w600)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Divider(height: 1, color: borderColor),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${item.totalRecords} Transactions',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary),
                                  ),
                                  Text(
                                    'Debits: ${currencyFormat.format(item.totalDebits)}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.dangerRed),
                                  ),
                                  Text(
                                    'Credits: ${currencyFormat.format(item.totalCredits)}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.successGreen),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormatBadge(String text, bool isDark, {bool isInfo = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isInfo
            ? (isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight)
            : AppTheme.gold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isInfo ? AppTheme.getBorderColor(isDark) : AppTheme.gold.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isInfo ? AppTheme.getTextSecondaryColor(isDark) : (isDark ? AppTheme.goldLight : AppTheme.goldDark),
        ),
      ),
    );
  }

  Widget _buildActionPill({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppTheme.getCardColor(isDark),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.getBorderColor(isDark)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppTheme.gold, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.getTextPrimaryColor(isDark))),
                    Text(subtitle, style: TextStyle(fontSize: 11, color: AppTheme.getTextSecondaryColor(isDark))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context, StatementImportBatch item) async {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final provider = context.read<StatementImportProvider>();
    final finance = context.read<FinanceProvider>();

    final impact = await provider.getDeleteBatchImpact(item.batchId);
    final expCount = impact?['expenses'] ?? 0;
    final incCount = impact?['incomes'] ?? 0;
    final totalTxns = impact?['total'] ?? (expCount + incCount);

    if (!context.mounted) return;

    final cardColor = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderColor = AppTheme.getBorderColor(isDark);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.dangerRed.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Delete Statement',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete this uploaded bank statement?',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.description_outlined, size: 16, color: AppTheme.gold),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.fileName,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.account_balance_outlined, size: 16, color: AppTheme.goldDark),
                      const SizedBox(width: 6),
                      Text(
                        'Bank: ${item.bankName}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary),
                      ),
                    ],
                  ),
                  if (totalTxns > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.sync_alt_rounded, size: 16, color: AppTheme.successGreen),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Associated: $totalTxns transactions ($expCount expenses, $incCount incomes)',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? AppTheme.goldLight : AppTheme.goldDark),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Choose how to proceed:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: textSecondary)),
          ),
          OutlinedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final res = await provider.deleteBatch(item.batchId, deleteTransactions: false);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res['message'] ?? 'Statement deleted. Transactions preserved.'),
                    backgroundColor: AppTheme.primaryNavyDark,
                  ),
                );
              }
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.gold),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete Statement Only', style: TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final res = await provider.deleteBatch(item.batchId, deleteTransactions: true);
              await finance.refreshAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res['message'] ?? 'Statement and transactions deleted.'),
                    backgroundColor: AppTheme.dangerRed,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              totalTxns > 0 ? 'Delete Statement & $totalTxns Txns' : 'Delete All Records',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
