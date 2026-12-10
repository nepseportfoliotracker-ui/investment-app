import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../theme.dart';
import 'transactions_tab.dart';

/// Month grid marking the days with buys (green) and sells (red).
/// Tapping a day lists its trades underneath.
class TradeCalendar extends StatefulWidget {
  const TradeCalendar({super.key, required this.trades});

  final List<TradeEvent> trades;

  @override
  State<TradeCalendar> createState() => _TradeCalendarState();
}

class _TradeCalendarState extends State<TradeCalendar> {
  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  late DateTime _month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = _latestDayIn(_month);
  }

  /// "2026-10-06T22:34:20" -> 2026-10-06 (local date, no time).
  static DateTime? _day(String ts) {
    final d = DateTime.tryParse(ts.length >= 10 ? ts.substring(0, 10) : ts);
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  Map<DateTime, List<TradeEvent>> get _byDay {
    final out = <DateTime, List<TradeEvent>>{};
    for (final t in widget.trades) {
      final d = _day(t.ts);
      if (d != null) out.putIfAbsent(d, () => []).add(t);
    }
    return out;
  }

  DateTime? _latestDayIn(DateTime month) {
    DateTime? best;
    for (final d in _byDay.keys) {
      if (d.year == month.year && d.month == month.month) {
        if (best == null || d.isAfter(best)) best = d;
      }
    }
    return best;
  }

  void _shift(int months) {
    setState(() {
      _month = DateTime(_month.year, _month.month + months);
      _selected = _latestDayIn(_month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final byDay = _byDay;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final atCurrent = _month.year == now.year && _month.month == now.month;

    final first = DateTime(_month.year, _month.month);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday % 7; // Sunday = 0
    final cells = ((lead + daysInMonth + 6) ~/ 7) * 7;

    var buys = 0, sells = 0;
    byDay.forEach((d, ts) {
      if (d.year == _month.year && d.month == _month.month) {
        for (final t in ts) {
          t.isBuy ? buys++ : sells++;
        }
      }
    });

    final dayTrades = _selected == null
        ? const <TradeEvent>[]
        : (byDay[_selected!] ?? const <TradeEvent>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => _shift(-1),
              icon: const Icon(Icons.chevron_left, size: 20),
              visualDensity: VisualDensity.compact,
              tooltip: 'Previous month',
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    DateFormat('MMMM yyyy').format(_month),
                    style: T.sans(weight: FontWeight.w600, color: T.textStrong),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$buys buy${buys == 1 ? '' : 's'}',
                          style: T.sans(size: 11, color: T.up),
                        ),
                        TextSpan(
                          text: '  ·  ',
                          style: T.sans(size: 11, color: T.faint),
                        ),
                        TextSpan(
                          text: '$sells sell${sells == 1 ? '' : 's'}',
                          style: T.sans(size: 11, color: T.down),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: atCurrent ? null : () => _shift(1),
              icon: const Icon(Icons.chevron_right, size: 20),
              visualDensity: VisualDensity.compact,
              tooltip: 'Next month',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final w in _weekdays)
              Expanded(
                child: Center(
                  child: Text(w, style: T.sans(size: 10, color: T.faint)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1,
          children: [
            for (var i = 0; i < cells; i++)
              if (i < lead || i >= lead + daysInMonth)
                const SizedBox.shrink()
              else
                _cell(
                  DateTime(_month.year, _month.month, i - lead + 1),
                  byDay,
                  today,
                ),
          ],
        ),
        if (_selected != null) ...[
          const SizedBox(height: 16),
          Text(
            DateFormat('EEE, d MMM yyyy').format(_selected!),
            style: T.sans(size: 12, color: T.muted),
          ),
          if (dayTrades.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No trades on this day.',
                style: T.sans(color: T.faint),
              ),
            )
          else
            for (final t in dayTrades) TradeRow(t),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'No trades this month.',
              style: T.sans(size: 12, color: T.faint),
            ),
          ),
      ],
    );
  }

  Widget _cell(
    DateTime d,
    Map<DateTime, List<TradeEvent>> byDay,
    DateTime today,
  ) {
    final ts = byDay[d] ?? const <TradeEvent>[];
    final hasBuy = ts.any((t) => t.isBuy);
    final hasSell = ts.any((t) => !t.isBuy);
    final selected = d == _selected;
    final isToday = d == today;
    final future = d.isAfter(today);

    return InkWell(
      onTap: () => setState(() => _selected = d),
      borderRadius: BorderRadius.circular(T.radius),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: selected ? T.hover : null,
          borderRadius: BorderRadius.circular(T.radius),
          border: Border.all(
            color: selected
                ? T.accent
                : isToday
                ? T.line
                : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${d.day}',
              style: T.mono(
                size: 12,
                weight: ts.isEmpty ? FontWeight.w400 : FontWeight.w600,
                color: future
                    ? T.faint
                    : ts.isEmpty
                    ? T.muted
                    : T.textStrong,
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasBuy) _dot(T.up),
                  if (hasBuy && hasSell) const SizedBox(width: 3),
                  if (hasSell) _dot(T.down),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
    width: 5,
    height: 5,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
  );
}
