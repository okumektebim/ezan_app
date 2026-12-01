import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/ug.dart';
import '../models/prayer_day.dart';
import '../state/app_state.dart';
import '../widgets/brand.dart';

String _hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final state = AppState.instance;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final today = state.today;
        return Scaffold(
          appBar: BrandAppBar(
            title: state.cityName.isEmpty ? Ug.appName : state.cityName,
          ),
          body: RefreshIndicator(
            onRefresh: () => state.load(force: true),
            child: LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= 900;
              final left = _leftColumn(context, today);
              final right = _rightColumn(context, today);
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.error != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(state.error!),
                      ),
                    ),
                  if (today == null && state.error != null) ...[
                    const SizedBox(height: 12),
                    const HeaderPhoto(height: 170),
                  ],
                  if (today != null)
                    wide
                        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: Column(children: left)),
                            const SizedBox(width: 24),
                            Expanded(child: Column(children: right)),
                          ])
                        : Column(children: [...left, ...right]),
                ],
              );
            }),
          ),
        );
      },
    );
  }

  // ---- Sol sütun: tarih, sıradaki vakit, vakit listesi ----
  List<Widget> _leftColumn(BuildContext context, PrayerDay? today) {
    if (today == null) return [];
    final tt = Theme.of(context).textTheme;
    final next = state.next;
    return [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(today.hijriUg, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          Text(Ug.gregorianWithDay(today.date), style: tt.bodyMedium),
        ]),
      ),
      const SizedBox(height: 12),
      if (today.isFastingDay)
        Card(
          color: const Color(0xFFFFF0CC),
          child: ListTile(
            leading: const Icon(Icons.nights_stay_outlined),
            title: Text(Ug.todayFast(today.fastingLabel),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
      if (next != null)
        Card(
          color: Brand.teal,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${Ug.nextPrayer}: ${next.$1}',
                      style: tt.titleMedium?.copyWith(color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(_hm(next.$2),
                      style: tt.displaySmall
                          ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                  Text(_remaining(next.$2), style: const TextStyle(color: Colors.white70)),
                ]),
              ),
              const AppLogo(size: 56),
            ]),
          ),
        ),
      const SizedBox(height: 8),
      Card(
        child: Column(children: [
          for (final k in PrayerDay.prayerKeys)
            ListTile(
              dense: true,
              tileColor: (next != null && next.$1 == PrayerDay.prayerNames[k])
                  ? const Color(0xFFE3F1EE)
                  : null,
              title: Text(
                (k == 'ogle' && today.date.weekday == DateTime.friday)
                    ? Ug.friday
                    : PrayerDay.prayerNames[k]!,
              ),
              trailing: Text(_hm(today.times[k]!), style: tt.titleMedium),
            ),
        ]),
      ),
    ];
  }

  // ---- Sağ sütun: namaz takibi, mekruh vakitler, oruç günleri ----
  List<Widget> _rightColumn(BuildContext context, PrayerDay? today) {
    if (today == null) return [];
    final tt = Theme.of(context).textTheme;
    final fasts = state.upcomingFasts;
    final t = today.times;
    const m = Duration(minutes: 45); // yaklaşık süre
    return [
      // Günlük namaz takibi
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Ug.todayPrayed, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            Text(Ug.todayPrayedHint, style: tt.bodySmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final k in const ['imsak', 'ogle', 'ikindi', 'aksam', 'yatsi'])
                FilterChip(
                  label: Text(PrayerDay.prayerNames[k]!),
                  selected: state.isPrayed(today.date, k),
                  onSelected: (_) => state.togglePrayed(today.date, k),
                ),
            ]),
          ]),
        ),
      ),
      // Mekruh vakitler (yaklaşık)
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Ug.makruhTitle, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            _makruhRow(Ug.makruhSunrise, t['gunes']!, t['gunes']!.add(m)),
            _makruhRow(Ug.makruhNoon, t['ogle']!.subtract(m), t['ogle']!),
            _makruhRow(Ug.makruhSunset, t['aksam']!.subtract(m), t['aksam']!),
          ]),
        ),
      ),
      if (fasts.isNotEmpty) ...[
        const SizedBox(height: 8),
        const OrnamentBand(height: 18),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(Ug.upcomingFasts,
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        for (final d in fasts)
          ListTile(
            dense: true,
            leading: Icon(d.isWhiteDay ? Icons.brightness_high : Icons.event_repeat,
                color: Brand.ochre),
            title: Text(d.fastingLabel),
            subtitle: Text(Ug.gregorianWithDay(d.date)),
          ),
      ],
    ];
  }

  Widget _makruhRow(String label, DateTime from, DateTime to) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(label)),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text('${_hm(from)} – ${_hm(to)}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
      );

  String _remaining(DateTime t) {
    final d = t.difference(DateTime.now());
    return Ug.remaining(d.inHours, d.inMinutes % 60);
  }
}
