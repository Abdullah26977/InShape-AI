import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';

class TrendChartPoint {
  const TrendChartPoint({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

class NeonTrendLineChart extends StatelessWidget {
  const NeonTrendLineChart({
    super.key,
    required this.points,
    required this.lineColor,
    required this.unitSuffix,
    this.minY,
    this.maxY,
  });

  final List<TrendChartPoint> points;
  final Color lineColor;
  final String unitSuffix;
  final double? minY;
  final double? maxY;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 170,
        child: Center(
          child: Text(
            'Complete a session or log data to see your trend',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].value),
    ];

    final values = points.map((p) => p.value).toList();
    final low = minY ?? (values.reduce((a, b) => a < b ? a : b) - 2);
    final high = maxY ?? (values.reduce((a, b) => a > b ? a : b) + 2);

    return SizedBox(
      height: 185,
      child: LineChart(
        LineChartData(
          minY: low,
          maxY: high <= low ? low + 10 : high,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppColors.borderTranslucent,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, _) => Text(
                  value.toStringAsFixed(0),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: points.length > 6
                    ? (points.length / 4).ceilToDouble()
                    : 1,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[idx].label,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.charcoalElevated,
              getTooltipItems: (touchedSpots) => touchedSpots
                  .map(
                    (spot) => LineTooltipItem(
                      '${spot.y.toStringAsFixed(1)} $unitSuffix',
                      TextStyle(
                        color: lineColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: lineColor,
              barWidth: 3,
              dotData: FlDotData(
                show: points.length <= 12,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 3.5,
                  color: lineColor,
                  strokeWidth: 1.5,
                  strokeColor: AppColors.obsidian,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    lineColor.withValues(alpha: 0.25),
                    lineColor.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalorieAdherenceBarChart extends StatelessWidget {
  const CalorieAdherenceBarChart({
    super.key,
    required this.points,
    required this.targetCalories,
  });

  final List<TrendChartPoint> points;
  final int targetCalories;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 170,
        child: Center(
          child: Text(
            'Scan or log meals to track daily calories',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    final maxVal = points
        .map((p) => p.value)
        .fold<double>(targetCalories.toDouble(), (a, b) => a > b ? a : b);

    return SizedBox(
      height: 185,
      child: BarChart(
        BarChartData(
          maxY: maxVal * 1.15,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppColors.borderTranslucent,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (value, _) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[idx].label,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.charcoalElevated,
              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                '${rod.toY.round()} kcal',
                const TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: points[i].value,
                    width: points.length > 10 ? 8 : 16,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    color: points[i].value == 0
                        ? AppColors.charcoalElevated
                        : (points[i].value > targetCalories * 1.1
                            ? AppColors.coralRed
                            : AppColors.gold),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
