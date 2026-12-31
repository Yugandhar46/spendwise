import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';

class InsightsScreen extends StatefulWidget {
  final List<Expense> expenses;

  const InsightsScreen({super.key, required this.expenses});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late DateTime _month; // the month being shown (always day 1)

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  double _monthTotal(DateTime month) {
    double total = 0;
    for (final e in widget.expenses) {
      if (isSameMonth(e.date, month)) total += e.amount;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrentMonth = isSameMonth(_month, now);

    final monthExpenses =
        widget.expenses.where((e) => isSameMonth(e.date, _month)).toList();
    final total = _monthTotal(_month);

    // Total per category, biggest first
    final Map<Category, double> byCategory = {};
    for (final e in monthExpenses) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }
    final entries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Daily average (only counts days that have passed in the current month)
    final daysCounted = isCurrentMonth
        ? now.day
        : DateTime(_month.year, _month.month + 1, 0).day;
    final dailyAverage = total / daysCounted;

    // Last 6 months for the bar chart
    final lastSix =
        List.generate(6, (i) => DateTime(now.year, now.month - 5 + i));
    final sixTotals = lastSix.map(_monthTotal).toList();
    final maxSix = sixTotals.fold<double>(0, math.max);

    return Scaffold(
      appBar: AppBar(title: const Text('Charts and insights')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Month selector
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _changeMonth(-1),
              ),
              Text(
                monthLabel(_month),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                icon: const Icon(Icons.chevron_right),
                onPressed: isCurrentMonth ? null : () => _changeMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Summary numbers
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _Stat(label: 'Total spent', value: money(total)),
                  _Stat(label: 'Daily average', value: money(dailyAverage)),
                  _Stat(label: 'Expenses', value: '${monthExpenses.length}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Donut chart by category
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Where your money went',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No expenses in ${monthLabel(_month)}.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else ...[
                    Center(
                      child: SizedBox(
                        width: 200,
                        height: 200,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(200, 200),
                              painter: _DonutPainter(
                                values: entries.map((e) => e.value).toList(),
                                colors: entries.map((e) => e.key.color).toList(),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(color: Colors.black54),
                                ),
                                Text(
                                  money(total),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final entry in entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor:
                                  entry.key.color.withValues(alpha: 0.15),
                              child: Icon(
                                entry.key.icon,
                                size: 16,
                                color: entry.key.color,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(entry.key.label)),
                            Text(
                              money(entry.value),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            SizedBox(
                              width: 48,
                              child: Text(
                                '${(entry.value / total * 100).toStringAsFixed(0)}%',
                                textAlign: TextAlign.right,
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 24),
                    Text(
                      'Your biggest spending is '
                      '${entries.first.key.label.toLowerCase()} '
                      '(${(entries.first.value / total * 100).toStringAsFixed(0)}% '
                      'of the month).',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Last 6 months
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Last 6 months',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 130,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (int i = 0; i < lastSix.length; i++)
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  sixTotals[i] > 0
                                      ? sixTotals[i].toStringAsFixed(0)
                                      : '',
                                  style: const TextStyle(fontSize: 10),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  height: maxSix > 0
                                      ? math.max(2.0, 80 * sixTotals[i] / maxSix)
                                      : 2.0,
                                  decoration: BoxDecoration(
                                    color: isSameMonth(lastSix[i], _month)
                                        ? Colors.indigo
                                        : Colors.indigo.withValues(alpha: 0.3),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  monthShort(lastSix[i]),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// One number with a small label under it
class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

// Draws a donut (a ring split into coloured slices)
class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  _DonutPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 14,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 28;

    if (total <= 0) {
      paint.color = Colors.grey.shade300;
      canvas.drawArc(rect, 0, 2 * math.pi, false, paint);
      return;
    }

    double start = -math.pi / 2; // start at the top
    for (int i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      paint.color = colors[i];
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}
