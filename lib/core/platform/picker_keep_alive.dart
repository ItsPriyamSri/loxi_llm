import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logging/app_logger.dart';

/// Must match `CHANNEL` in `MainActivity.kt`. A test checks that it does.
@visibleForTesting
const pickerKeepAliveChannel = 'loki/picker_keep_alive';

const _channel = MethodChannel(pickerKeepAliveChannel);

/// Picks in flight. A double-tap can start a second pick that file_picker
/// rejects at once; the service must stay up until the last pick ends.
int _activePicks = 0;

/// Runs [pick] (a system file picker) while an Android foreground service
/// keeps the app alive.
///
/// A loaded model holds gigabytes of native memory. With the picker in
/// front, Android's low-memory killer kills the app first, so the app
/// restarted from scratch and the picked file was lost. See
/// `PickerKeepAliveService.kt`. Anywhere else this just runs [pick].
///
/// Returns null when file_picker rejects [pick] with `already_active`: a
/// second tap while the first picker is opening. The first pick carries on,
/// so the second one is treated as "nothing picked". Any other error is
/// rethrown.
Future<T?> whileKeepingAppAlive<T>(Future<T?> Function() pick) async {
  if (defaultTargetPlatform != TargetPlatform.android) return pick();
  // Start inside the try, so the count always goes back down, even if
  // start throws.
  final first = _activePicks++ == 0;
  try {
    // Awaited: the start command must reach Android before the picker
    // does, so the service is in the foreground before the app is covered.
    if (first) await _invoke('start');
    return await pick();
  } on PlatformException catch (e) {
    if (e.code != 'already_active') rethrow;
    AppLogger.instance.info('PickerKeepAlive', 'Ignored a second pick');
    return null;
  } finally {
    if (--_activePicks == 0) await _invoke('stop');
  }
}

/// A failed call never blocks the pick: without the service the picker
/// still works, the app is just killable again.
Future<void> _invoke(String method) async {
  try {
    await _channel.invokeMethod<void>(method);
  } on Exception catch (e) {
    AppLogger.instance.warn('PickerKeepAlive', '$method failed: $e');
  }
}
