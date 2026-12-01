import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/ug.dart';
import '../widgets/brand.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  int _count = 0;
  int _target = 33; // 0 = hedefsiz (sınırsız)
  static const _targets = [33, 99, 100, 0];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      setState(() {
        _count = p.getInt('tasbih_count') ?? 0;
        _target = p.getInt('tasbih_target') ?? 33;
      });
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('tasbih_count', _count);
    await p.setInt('tasbih_target', _target);
  }

  void _tap() {
    setState(() => _count++);
    if (_target != 0 && _count % _target == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _save();
  }

  void _reset() {
    setState(() => _count = 0);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final reached = _target != 0 && _count > 0 && _count % _target == 0;
    final round = _target == 0 ? _count : (_count % _target == 0 && _count > 0 ? _target : _count % _target);

    return Scaffold(
      appBar: BrandAppBar(
        title: Ug.tasbihTitle,
        actions: [
          IconButton(
            tooltip: Ug.tasbihReset,
            icon: const Icon(Icons.restart_alt),
            onPressed: _reset,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(Ug.tasbihTarget, style: tt.titleSmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final t in _targets)
                  ChoiceChip(
                    label: Text(t == 0 ? Ug.tasbihFree : '$t'),
                    selected: _target == t,
                    onSelected: (_) {
                      setState(() => _target = t);
                      _save();
                    },
                  ),
              ]),
              const SizedBox(height: 28),
              Semantics(
                button: true,
                label: Ug.tasbihTap,
                child: GestureDetector(
                  onTap: _tap,
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: reached ? Brand.ochre : Brand.teal,
                      border: Border.all(color: Brand.ochre, width: 6),
                    ),
                    alignment: Alignment.center,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$round',
                          style: const TextStyle(
                              fontSize: 72, fontWeight: FontWeight.w700, color: Colors.white)),
                      Text(_target == 0 ? '' : '/ $_target  ·  Σ $_count',
                          style: const TextStyle(color: Colors.white70, fontSize: 16)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(reached ? Ug.tasbihDone : Ug.tasbihTap, style: tt.titleMedium),
            ]),
          ),
        ),
      ),
    );
  }
}
