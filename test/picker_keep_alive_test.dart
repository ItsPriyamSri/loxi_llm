import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loki_llm/core/platform/picker_keep_alive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(pickerKeepAliveChannel);
  late List<String> calls;

  setUp(() {
    calls = [];
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('starts the service before the pick and stops it after', () async {
    final result = await whileKeepingAppAlive(() async {
      expect(calls, ['start']);
      return 'picked';
    });
    expect(result, 'picked');
    expect(calls, ['start', 'stop']);
  });

  test('stops the service when the pick throws', () async {
    await expectLater(
      whileKeepingAppAlive<void>(() async => throw StateError('denied')),
      throwsStateError,
    );
    expect(calls, ['start', 'stop']);
  });

  test('a rejected second pick returns null and does not stop the service '
      'early', () async {
    final first = whileKeepingAppAlive(
      () => Future<String>.delayed(
        const Duration(milliseconds: 10),
        () => 'picked',
      ),
    );
    final second = await whileKeepingAppAlive<String>(
      () async => throw PlatformException(code: 'already_active'),
    );
    expect(second, isNull);
    expect(calls, ['start']);
    expect(await first, 'picked');
    expect(calls, ['start', 'stop']);
  });

  test('any other picker error is still thrown', () async {
    await expectLater(
      whileKeepingAppAlive<void>(
        () async => throw PlatformException(code: 'unknown_path'),
      ),
      throwsA(isA<PlatformException>()),
    );
    expect(calls, ['start', 'stop']);
  });

  test('a failed start still runs the pick', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'start') {
        throw PlatformException(code: 'start_failed');
      }
      return null;
    });
    expect(await whileKeepingAppAlive(() async => 1), 1);
    expect(calls, ['start', 'stop']);
    // The count went back to zero: the next pick starts the service again.
    await whileKeepingAppAlive(() async => 2);
    expect(calls, ['start', 'stop', 'start', 'stop']);
  });

  test('a missing native channel does not block the pick', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    expect(await whileKeepingAppAlive(() async => 1), 1);
  });

  test('the Android side listens on the same channel name', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/abhisheksahu/lokillm/MainActivity.kt',
    ).readAsStringSync();
    expect(kotlin, contains('CHANNEL = "$pickerKeepAliveChannel"'));
  });

  test('does nothing native off Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await whileKeepingAppAlive(() async {});
    expect(calls, isEmpty);
  });
}
