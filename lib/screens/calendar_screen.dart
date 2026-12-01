import 'package:flutter/material.dart';

import '../l10n/ug.dart';
import '../models/prayer_day.dart';
import '../state/app_state.dart';
import '../widgets/brand.dart';

String _hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final month = state.month;
        final tt = Theme.of(context).textTheme;
        return Scaffold(
          appBar: BrandAppBar(title: Ug.calendarTitle),
          body: month.isEmpty
              ? Center(child: Text(state.error ?? '', textAlign: TextAlign.center))
              : LayoutBuilder(builder: (context, c) {
                  final wide = c.maxWidth >= 900;
                  final grid = _MonthGrid(month: month);
                  final table = _MonthTable(month: month);
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: wide
                        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            SizedBox(width: 420, child: grid),
                            const SizedBox(width: 24),
                            Expanded(child: table),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            grid,
                            const SizedBox(height: 20),
                            Text(Ug.monthTable,
                                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            table,
                          ]),
                  );
                }),
        );
      },
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final List<PrayerDay> month;
  const _MonthGrid({required this.month});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final first = month.first;
    final lead = first.date.weekday - 1; // Pazartesi başlangıç
    final todayN = DateTime.now();
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (final d in month)
        _cell(d, d.date.year == todayN.year && d.date.month == todayN.month && d.date.day == todayN.day),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(Ug.monthYear(first.date), style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      Text(Ug.hijri(first.hijriDay, first.hijriMonth, first.hijriYear),
          style: tt.bodyMedium),
      const SizedBox(height: 12),
      Row(children: [
        for (final w in Ug.weekdaysShort)
          Expanded(
            child: Center(
              child: Text(w, style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ),
      ]),
      const SizedBox(height: 6),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: cells,
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 16, runSpacing: 6, children: [
        _legend(Brand.ochre, Ug.legendWhite),
        _legend(const Color(0xFFFFF0CC), Ug.legendMonThu),
      ]),
    ]);
  }

  Widget _cell(PrayerDay d, bool isToday) {
    final white = d.isWhiteDay;
    final fast = d.isMonThu;
    final bg = white ? Brand.ochre : (fast ? const Color(0xFFFFF0CC) : Colors.white);
    final fg = white ? Colors.white : Brand.ink;
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isToday ? Brand.teal : const Color(0xFFDCCFB4),
          width: isToday ? 2.5 : 1,
        ),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('${d.date.day}',
            style: TextStyle(fontWeight: FontWeight.w700, color: fg, fontSize: 16)),
        Text('${d.hijriDay}',
            style: TextStyle(color: fg.withOpacity(0.8), fontSize: 11)),
      ]),
    );
  }

  Widget _legend(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFFDCCFB4)),
          ),
        ),
        const SizedBox(width: 6),
        Text(label),
      ]);
}

class _MonthTable extends StatelessWidget {
  final List<PrayerDay> month;
  const _MonthTable({required this.month});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 18,
        headingRowHeight: 40,
        dataRowMinHeight: 34,
        dataRowMaxHeight: 38,
        columns: [
          DataColumn(label: Text(Ug.colDate)),
          for (final k in PrayerDay.prayerKeys) DataColumn(label: Text(Ug.prayerNames[k]!)),
        ],
        rows: [
          for (final d in month)
            DataRow(
              color: d.isWhiteDay
                  ? WidgetStatePropertyAll(Brand.ochre.withOpacity(0.2))
                  : (d.isMonThu ? const WidgetStatePropertyAll(Color(0xFFFFF8E6)) : null),
              cells: [
                DataCell(Text('${d.date.day} ${Ug.weekdaysShort[d.date.weekday - 1]}')),
                for (final k in PrayerDay.prayerKeys) DataCell(Text(_hm(d.times[k]!))),
              ],
            ),
        ],
      ),
    );
  }
}
