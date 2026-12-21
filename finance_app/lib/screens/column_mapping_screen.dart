import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import 'transaction_review_screen.dart';

class ColumnMappingScreen extends StatefulWidget {
  final int batchId;
  final String fileName;
  final List<String> detectedHeaders;
  final List<List<String>> sampleRows;

  const ColumnMappingScreen({
    super.key,
    required this.batchId,
    required this.fileName,
    required this.detectedHeaders,
    required this.sampleRows,
  });

  @override
  State<ColumnMappingScreen> createState() => _ColumnMappingScreenState();
}

class _ColumnMappingScreenState extends State<ColumnMappingScreen> {
  int _dateCol = 0;
  int _descCol = 1;
  int? _debitCol;
  int? _creditCol;
  int? _amountCol;
  int? _typeCol;
  int? _balanceCol;
  int? _refCol;
  String _dateFormat = 'dd/MM/yyyy';

  bool _isSingleAmountMode = false;

  @override
  void initState() {
    super.initState();
    _autoDetectInitialColumns();
  }

  void _autoDetectInitialColumns() {
    final headers = widget.detectedHeaders.map((h) => h.toUpperCase().trim()).toList();

    for (int i = 0; i < headers.length; i++) {
      final h = headers[i];
      if (h.contains('DATE')) _dateCol = i;
      if (h.contains('NARR') || h.contains('DESC') || h.contains('PARTICULAR') || h.contains('DETAIL')) _descCol = i;
      if (h.contains('DEBIT') || h.contains('WITHDRAW') || h == 'DR') _debitCol = i;
      if (h.contains('CREDIT') || h.contains('DEPOSIT') || h == 'CR') _creditCol = i;
      if (h.contains('BAL')) _balanceCol = i;
      if (h.contains('REF') || h.contains('CHQ') || h.contains('UTR')) _refCol = i;
    }

    if (_debitCol == null && _creditCol == null) {
      for (int i = 0; i < headers.length; i++) {
        if (headers[i].contains('AMOUNT') || headers[i] == 'AMT') _amountCol = i;
        if (headers[i].contains('TYPE') || headers[i].contains('DR/CR')) _typeCol = i;
      }
      if (_amountCol != null) _isSingleAmountMode = true;
    }
  }

  Future<void> _submitMapping() async {
    final provider = context.read<StatementImportProvider>();

    final mapping = <String, dynamic>{
      'dateColIndex': _dateCol,
      'descColIndex': _descCol,
      'dateFormat': _dateFormat,
    };

    if (_isSingleAmountMode) {
      mapping['amountColIndex'] = _amountCol;
      mapping['typeColIndex'] = _typeCol;
    } else {
      mapping['debitColIndex'] = _debitCol;
      mapping['creditColIndex'] = _creditCol;
    }

    if (_balanceCol != null) mapping['balanceColIndex'] = _balanceCol;
    if (_refCol != null) mapping['refColIndex'] = _refCol;

    final success = await provider.submitColumnMapping(
      batchId: widget.batchId,
      mapping: mapping,
    );

    if (!mounted) return;

    if (success && provider.currentBatch != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TransactionReviewScreen(batchId: provider.currentBatch!.batchId),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to apply column mapping.'),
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
        title: const Text('Map Statement Columns'),
        backgroundColor: isDark ? AppTheme.surfaceNavy : AppTheme.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instructions banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded, color: AppTheme.gold, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unrecognized Bank Layout',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Select which columns in ${widget.fileName} correspond to Date, Description, and Debit/Credit.',
                          style: TextStyle(fontSize: 12, color: textSecondary, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Mapping Dropdowns Container
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Core Columns', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textPrimary)),
                  const SizedBox(height: 16),

                  _buildDropdownRow(
                    label: 'Transaction Date *',
                    value: _dateCol,
                    onChanged: (val) => setState(() => _dateCol = val ?? 0),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),

                  _buildDropdownRow(
                    label: 'Description / Narration *',
                    value: _descCol,
                    onChanged: (val) => setState(() => _descCol = val ?? 1),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),

                  // Amount mode toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Separate Debit / Credit columns?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondary)),
                      Switch(
                        value: !_isSingleAmountMode,
                        activeColor: AppTheme.gold,
                        onChanged: (val) => setState(() => _isSingleAmountMode = !val),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (!_isSingleAmountMode) ...[
                    _buildDropdownRow(
                      label: 'Withdrawal / Debit Column',
                      value: _debitCol,
                      allowNull: true,
                      onChanged: (val) => setState(() => _debitCol = val),
                      isDark: isDark,
                    ),
                    const SizedBox(height: 12),
                    _buildDropdownRow(
                      label: 'Deposit / Credit Column',
                      value: _creditCol,
                      allowNull: true,
                      onChanged: (val) => setState(() => _creditCol = val),
                      isDark: isDark,
                    ),
                  ] else ...[
                    _buildDropdownRow(
                      label: 'Amount Column',
                      value: _amountCol,
                      allowNull: true,
                      onChanged: (val) => setState(() => _amountCol = val),
                      isDark: isDark,
                    ),
                    const SizedBox(height: 12),
                    _buildDropdownRow(
                      label: 'Dr/Cr Indicator Column',
                      value: _typeCol,
                      allowNull: true,
                      onChanged: (val) => setState(() => _typeCol = val),
                      isDark: isDark,
                    ),
                  ],
                  const SizedBox(height: 14),

                  _buildDropdownRow(
                    label: 'Closing Balance (Optional)',
                    value: _balanceCol,
                    allowNull: true,
                    onChanged: (val) => setState(() => _balanceCol = val),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),

                  _buildDropdownRow(
                    label: 'Reference / UTR (Optional)',
                    value: _refCol,
                    allowNull: true,
                    onChanged: (val) => setState(() => _refCol = val),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),

                  // Date Format Dropdown
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Date Format',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondary),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _dateFormat,
                              isExpanded: true,
                              dropdownColor: cardColor,
                              style: TextStyle(color: textPrimary, fontSize: 13, fontWeight: FontWeight.w700),
                              items: const [
                                DropdownMenuItem(value: 'dd/MM/yyyy', child: Text('dd/MM/yyyy (01/11/2026)')),
                                DropdownMenuItem(value: 'dd-MM-yyyy', child: Text('dd-MM-yyyy (01-11-2026)')),
                                DropdownMenuItem(value: 'yyyy-MM-dd', child: Text('yyyy-MM-dd (2026-11-01)')),
                                DropdownMenuItem(value: 'dd-MMM-yyyy', child: Text('dd-MMM-yyyy (01-Nov-2026)')),
                                DropdownMenuItem(value: 'MM/dd/yyyy', child: Text('MM/dd/yyyy (11/01/2026)')),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _dateFormat = val);
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: provider.isLoading ? null : _submitMapping,
                icon: provider.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: AppTheme.primaryNavyDark, strokeWidth: 2.5),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, color: AppTheme.primaryNavyDark),
                label: Text(
                  provider.isLoading ? 'Parsing Statement...' : 'Process & Categorize Transactions',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryNavyDark,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownRow({
    required String label,
    required int? value,
    required ValueChanged<int?> onChanged,
    required bool isDark,
    bool allowNull = false,
  }) {
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderColor = AppTheme.getBorderColor(isDark);
    final cardColor = AppTheme.getCardColor(isDark);

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondary),
          ),
        ),
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                value: (value != null && value < widget.detectedHeaders.length) ? value : null,
                isExpanded: true,
                dropdownColor: cardColor,
                style: TextStyle(color: textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                hint: Text('None', style: TextStyle(color: textSecondary)),
                items: [
                  if (allowNull)
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('None / Ignored', style: TextStyle(fontStyle: FontStyle.italic)),
                    ),
                  for (int i = 0; i < widget.detectedHeaders.length; i++)
                    DropdownMenuItem<int?>(
                      value: i,
                      child: Text(
                        'Col ${i + 1}: ${widget.detectedHeaders[i]}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
