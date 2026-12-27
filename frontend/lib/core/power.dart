import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether the phone is saving battery (Low Power Mode on an iPhone, Battery
/// Saver on Android). The films then show a still picture instead.
class PowerSaving extends ValueNotifier<bool> {
  PowerSaving._() : super(false) {
    _phone.setMethodCallHandler((call) async {
      if (call.method == 'saving') value = call.arguments == true;
    });
  }

  static final PowerSaving instance = PowerSaving._();
  static const _phone = MethodChannel('ridify/power');

  /// Asks the phone. Any answer but yes means films may play.
  Future<bool> ask() async {
    try {
      value = await _phone.invokeMethod<bool>('saving') ?? false;
    } on PlatformException catch (e) {
      debugPrint('Battery mode unknown: $e');
    } on MissingPluginException {
      // Not on this platform
    }
    return value;
  }
}
