import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/dashboard_summary.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class MonthlyIncomeExpenseChart extends StatelessWidget {
  final List<MonthlyChartPoint> chartData;
  final bool isDark;

  const MonthlyIncomeExpenseChart({
    super.key,
    required this.chartData,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final incomeColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0F172A); // Blue-cyan in dark, Deep Navy in light
    const expenseColor = AppTheme.gold; // Gold for expenses

    if (chartData.isEmpty) {
      return Container(
        height: 190,
        alignment: Alignment.center,
        child: Text(
          'No chart data available for this period',
          style: TextStyle(color: AppTheme.getTextMutedColor(isDark)),
        ),
      );
    }

    double maxY = 0;
    for (var point in chartData) {
      if (point.income > maxY) maxY = point.income;
      if (point.expense > maxY) maxY = point.expense;
    }
    if (maxY == 0) maxY = 10000;
    maxY = maxY * 1.25;

    return Column(
      children: [
        // Legend Row
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildLegendItem('Income', incomeColor),
            const SizedBox(width: 16),
            _buildLegendItem('Expenses', expenseColor),
          ],
        ),
        const SizedBox(height: 16),

        // Bar Chart
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => isDark ? AppTheme.cardDark : AppTheme.primaryNavy,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final isIncome = rodIndex == 0;
                    final title = isIncome ? 'Income' : 'Expense';
                    final value = CurrencyFormatter.format(rod.toY);
                    return BarTooltipItem(
                      '$title\n$value',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < chartData.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            chartData[index].monthName,
                            style: TextStyle(
                              color: AppTheme.getTextSecondaryColor(isDark),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                    reservedSize: 28,
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: isDark ? AppTheme.borderDark.withValues(alpha: 0.6) : AppTheme.borderLight,
                  strokeWidth: 1,
                  dashArray: [4, 4],
                ),
              ),
              barGroups: chartData.asMap().entries.map((entry) {
                final index = entry.key;
                final point = entry.value;

                return BarChartGroupData(
                  x: index,
                  barsSpace: 5,
                  barRods: [
                    // Income Bar
                    BarChartRodData(
                      toY: point.income,
                      color: incomeColor,
                      width: 9,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                    ),
                    // Expense Bar
                    BarChartRodData(
                      toY: point.expense,
                      color: expenseColor,
                      width: 9,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
