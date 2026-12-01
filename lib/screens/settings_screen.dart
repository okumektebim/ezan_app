import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../l10n/ug.dart';
import '../models/prayer_day.dart';
import '../models/settings.dart';
import '../services/prayer_api.dart';
import '../services/silent_service.dart';
import '../services/status_service.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../widgets/brand.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  final state = AppState.instance;
  final _city = TextEditingController();
  final _country = TextEditingController();

  String? _msg;
  bool _busy = false;
  List<String> _bundled = [];

  AppSettings get s => state.settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.refreshSilentAccess();
    SoundService.bundled().then((l) {
      if (mounted) setState(() => _bundled = l);
    });
  }

  @override
  void dispose() {
    SoundService.stopPreview();
    WidgetsBinding.instance.removeObserver(this);
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  // Ayarlardan dönünce "Rahatsız Etmeyin" iznini yeniden kontrol et.
  @override
  void didChangeAppLifecycleState(AppLifecycleState l) {
    if (l == AppLifecycleState.resumed) state.refreshSilentAccess();
  }

  // ---- Konum (giriş gerekmez) ----
  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      await f();
    } catch (e) {
      _msg = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _useGps() => _run(() async {
        if (!await Geolocator.isLocationServiceEnabled()) throw Ug.locationNeeded;
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
          throw Ug.locationNeeded;
        }
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
        );
        await SavedLocation.gps(pos.latitude, pos.longitude, Ug.currentGpsName).save();
        await state.load(force: true);
        _msg = state.error ?? Ug.locationSaved;
      });

  Future<void> _useCity() => _run(() async {
        final c = _city.text.trim(), k = _country.text.trim();
        if (c.isEmpty || k.isEmpty) return;
        await SavedLocation.city(c, k).save();
        await state.load(force: true);
        _msg = state.error ?? Ug.locationSaved;
      });

  Future<void> _save() async {
    await state.saveSettings();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Ug.saved)));
    }
  }

  // ---- Küçük yardımcılar ----
  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 6),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      );

  Widget _minutesDrop(String title, int value, List<int> options, ValueChanged<int> on,
          {bool zeroIsOnTime = false}) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        trailing: DropdownButton<int>(
          value: options.contains(value) ? value : options.first,
          items: [
            for (final m in options)
              DropdownMenuItem(
                  value: m, child: Text(m == 0 && zeroIsOnTime ? Ug.onTime : Ug.minutes(m))),
          ],
          onChanged: (v) => setState(() => on(v ?? value)),
        ),
      );

  // ---- Bildirim sesi ----
  Future<void> _chooseSound(PrayerPref pref, String v) async {
    SoundService.stopPreview();
    if (v == 'default') {
      setState(() => pref.setSound('default', '', ''));
    } else if (v == 'pick') {
      final p = await SoundService.pickFromPhone(
          currentUri: pref.soundType == 'uri' ? pref.soundValue : null);
      if (p != null) setState(() => pref.setSound('uri', p.uri, p.title));
    } else if (v == 'all') {
      for (final k in AppSettings.keys) {
        s.pref(k).setSound(pref.soundType, pref.soundValue, pref.soundLabel);
      }
      setState(() {});
    } else if (v.startsWith('raw:')) {
      final n = v.substring(4);
      setState(() => pref.setSound('raw', n, n));
    }
  }

  Widget _soundRow(PrayerPref pref) {
    final label = pref.soundType == 'default' || pref.soundLabel.isEmpty
        ? Ug.soundDefault
        : pref.soundLabel;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(Ug.sound),
      subtitle: Text(label),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: Ug.soundPreview,
          icon: const Icon(Icons.play_arrow),
          onPressed: () => SoundService.preview(pref.soundType, pref.soundValue),
        ),
        IconButton(
          tooltip: Ug.soundStop,
          icon: const Icon(Icons.stop),
          onPressed: SoundService.stopPreview,
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (v) => _chooseSound(pref, v),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'default', child: Text(Ug.soundDefault)),
            if (_bundled.isEmpty)
              PopupMenuItem(enabled: false, child: Text(Ug.soundNoBundled))
            else ...[
              PopupMenuItem(enabled: false, child: Text(Ug.soundBundledHeader)),
              for (final n in _bundled) PopupMenuItem(value: 'raw:$n', child: Text(n)),
            ],
            PopupMenuItem(value: 'pick', child: Text(Ug.soundPickPhone)),
            const PopupMenuDivider(),
            PopupMenuItem(value: 'all', child: Text(Ug.soundApplyAll)),
          ],
        ),
      ]),
    );
  }

  Widget _prayerTile(String key) {
    final pref = s.pref(key);
    final name = PrayerDay.prayerNames[key]!;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        shape: const Border(),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text([
          if (pref.notify) Ug.notifyThis,
          if (pref.silent) Ug.silentSection,
        ].join(' · ')),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(Ug.notifyThis),
                value: pref.notify,
                onChanged: (v) => setState(() => pref.notify = v),
              ),
              if (pref.notify)
                _minutesDrop(Ug.leadBefore, pref.lead, const [0, 5, 10, 15, 20, 30],
                    (v) => pref.lead = v,
                    zeroIsOnTime: true),
              if (pref.notify && SoundService.supported) _soundRow(pref),
              if (key != 'gunes') ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.silentThis),
                  value: pref.silent,
                  onChanged: (v) => setState(() => pref.silent = v),
                ),
                if (pref.silent)
                  _minutesDrop(Ug.silentDuration, pref.silentMinutes,
                      const [10, 15, 20, 30, 45, 60], (v) => pref.silentMinutes = v),
              ],
            ]),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final iosNoSilent = !SilentService.supported;
    return Scaffold(
      appBar: BrandAppBar(title: Ug.settings),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_busy) const LinearProgressIndicator(),

                // ---- Konum ----
                _section(Ug.locationSection),
                if (state.cityName.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.place, color: Brand.teal),
                    title: Text(state.cityName),
                  ),
                Text(Ug.locationHint),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _busy ? null : _useGps,
                  icon: const Icon(Icons.my_location),
                  label: Text(Ug.useGps),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _city,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                      labelText: Ug.cityLabel, border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _country,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                      labelText: Ug.countryLabel, border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(
                    onPressed: _busy ? null : _useCity, child: Text(Ug.useCity)),
                if (_msg != null)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(_msg!)),
                const SizedBox(height: 6),
                Text(Ug.sourceNote, style: Theme.of(context).textTheme.bodySmall),

                // ---- Her vakit için ayrı ayar ----
                const SizedBox(height: 12),
                const OrnamentBand(height: 18),
                _section(Ug.notifications),
                for (final k in AppSettings.keys) _prayerTile(k),

                // ---- Cuma ----
                _section(Ug.fridaySection),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.fridayReminder),
                  value: s.fridayReminder,
                  onChanged: (v) => setState(() => s.fridayReminder = v),
                ),
                if (s.fridayReminder)
                  _minutesDrop(Ug.fridayLead, s.fridayLead, const [15, 30, 45, 60, 90, 120],
                      (v) => s.fridayLead = v),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.fridaySilent),
                  value: s.fridaySilent,
                  onChanged: (v) => setState(() => s.fridaySilent = v),
                ),
                if (s.fridaySilent)
                  _minutesDrop(Ug.silentDuration, s.fridaySilentMinutes,
                      const [30, 45, 60, 75, 90], (v) => s.fridaySilentMinutes = v),

                // ---- Sessiz mod izni ----
                _section(Ug.silentSection),
                if (iosNoSilent)
                  Text(Ug.silentIosNote)
                else
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      state.silentAccess ? Icons.check_circle : Icons.warning_amber,
                      color: state.silentAccess ? Brand.teal : Brand.ochre,
                    ),
                    title: Text(state.silentAccess ? Ug.silentGranted : Ug.silentNeedAccess),
                    trailing: state.silentAccess
                        ? null
                        : FilledButton.tonal(
                            onPressed: SilentService.openAccessSettings,
                            child: Text(Ug.silentGrant),
                          ),
                  ),

                // ---- Bildirim çubuğu satırı ve ana ekran widget'ı ----
                if (StatusService.supported) ...[
                  _section(Ug.statusSection),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(Ug.statusNotif),
                    subtitle: Text(Ug.statusNotifHint),
                    value: s.statusNotif,
                    onChanged: (v) => setState(() => s.statusNotif = v),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.widgets_outlined),
                      label: Text(Ug.widgetAdd),
                      onPressed: () async {
                        final ok = await StatusService.pinWidget();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(ok ? Ug.widgetRequested : Ug.widgetManual)));
                      },
                    ),
                  ),
                ],

                // ---- Oruç ----
                _section(Ug.fastingSection),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.whiteDays),
                  value: s.whiteDays,
                  onChanged: (v) => setState(() => s.whiteDays = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.monThu),
                  value: s.monThu,
                  onChanged: (v) => setState(() => s.monThu = v),
                ),
                _minutesDrop(Ug.sahurAlert, s.sahurLead, const [10, 20, 30, 45, 60, 90],
                    (v) => s.sahurLead = v),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.eveningBefore),
                  trailing: DropdownButton<int>(
                    value: s.eveningHour,
                    items: const [19, 20, 21, 22]
                        .map((h) => DropdownMenuItem(value: h, child: Text('$h:00')))
                        .toList(),
                    onChanged: (v) => setState(() => s.eveningHour = v ?? 21),
                  ),
                ),

                // ---- Ramazan ----
                _section(Ug.ramadanSection),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(Ug.ramadanAlerts),
                  value: s.ramadanAlerts,
                  onChanged: (v) => setState(() => s.ramadanAlerts = v),
                ),
                if (s.ramadanAlerts)
                  _minutesDrop(Ug.iftarLead, s.iftarLead, const [0, 5, 10, 15, 30],
                      (v) => s.iftarLead = v,
                      zeroIsOnTime: true),

                const SizedBox(height: 24),
                FilledButton.icon(
                    onPressed: _save, icon: const Icon(Icons.check), label: Text(Ug.save)),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
