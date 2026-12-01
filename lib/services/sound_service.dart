import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bildirim sesi seçimi (yalnızca Android).
/// Native taraf: android_native/MainActivity.kt
class PickedSound {
  final String uri;
  final String title;
  PickedSound(this.uri, this.title);
}

class SoundService {
  static const _ch = MethodChannel('ezan/sound');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Android'in zil sesi seçicisini açar. İptal edilirse null döner.
  static Future<PickedSound?> pickFromPhone({String? currentUri}) async {
    if (!supported) return null;
    try {
      final r = await _ch.invokeMapMethod<String, String>(
          'pick', {'current': currentUri});
      if (r == null || r['uri'] == null) return null;
      return PickedSound(r['uri']!, r['title'] ?? '');
    } catch (_) {
      return null;
    }
  }

  /// Uygulamaya gömülü sesler: android/app/src/main/res/raw/ezan_*.mp3|ogg
  static Future<List<String>> bundled() async {
    if (!supported) return [];
    try {
      return (await _ch.invokeListMethod<String>('listRaw')) ?? [];
    } catch (_) {
      return [];
    }
  }

  /// Sesi kısa süre çalar (önizleme). type: 'default' | 'raw' | 'uri'
  static Future<void> preview(String type, String value) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('preview', {'type': type, 'value': value});
    } catch (_) {}
  }

  static Future<void> stopPreview() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('stop');
    } catch (_) {}
  }
}
