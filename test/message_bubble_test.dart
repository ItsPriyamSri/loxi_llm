import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loki_llm/core/widgets/prism_icon.dart';
import 'package:loki_llm/features/chat/presentation/widgets/message_bubble.dart';

// Minimal valid 1x1 red PNG, used so Image.file has real bytes to decode.
const List<int> _tinyPngBytes = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, //
  0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41, //
  0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00, //
  0x00, 0x00, 0x03, 0x00, 0x01, 0xA0, 0x5B, 0xF3, //
  0x63, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, //
  0x44, 0xAE, 0x42, 0x60, 0x82, //
];

void main() {
  late File imageFile;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('message_bubble_test');
    imageFile = File('${dir.path}/img-1.png')..writeAsBytesSync(_tinyPngBytes);
  });

  tearDown(() async {
    if (imageFile.existsSync()) {
      await imageFile.parent.delete(recursive: true);
    }
  });

  testWidgets('streaming reply has no fade mask over the bubble',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'A reply that is still streaming',
            isUser: false,
            isStreaming: true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ShaderMask), findsNothing);
  });

  testWidgets('renders attached image above text when imagePath is set',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'what is in this photo?',
            imagePath: imageFile.path,
            isUser: true,
            isStreaming: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(
      find.text('what is in this photo?', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('renders no image when imagePath is null', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'just text',
            isUser: true,
            isStreaming: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
    expect(find.text('just text', findRichText: true), findsOneWidget);
  });

  testWidgets(
      'renders no Text widget for an image-only message (empty content)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: '',
            imagePath: imageFile.path,
            isUser: true,
            isStreaming: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('falls back to a broken-image placeholder for a missing file',
      (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              content: 'gone',
              imagePath: '/does/not/exist.png',
              isUser: true,
              isStreaming: false,
            ),
          ),
        ),
      );
      // Image.file's error callback fires via a real async File read —
      // runAsync lets that real Future actually resolve before we pump.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
    });

    expect(
      _glyph(PrismGlyph.brokenImage),
      findsOneWidget,
    );
  });

  testWidgets('assistant bubble renders markdown instead of raw markers',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'Hello **world**',
            isUser: false,
            isStreaming: false,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('**world**', findRichText: true), findsNothing);
    expect(find.textContaining('world', findRichText: true), findsOneWidget);
  });

  testWidgets('user bubble renders markdown instead of raw markers',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'keep **stars**',
            isUser: true,
            isStreaming: false,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('**stars**', findRichText: true), findsNothing);
    expect(find.textContaining('stars', findRichText: true), findsOneWidget);
  });

  // A fence right under a text line is drawn inline by gpt_markdown. Under
  // the old IntrinsicWidth wrapper its code block threw a RenderFlex error,
  // which broke the chat list and showed the red `_elements.contains` screen.
  for (final reply in [
    'Run this:\n```',
    'Run this:\n```bash\nnpm i',
    'Run this:\n```bash\nnpm i\n```',
    '1. Install:\n\n   ```bash\n   npm i',
  ]) {
    testWidgets('code fence under a text line lays out: ${jsonEncode(reply)}',
        (tester) async {
      for (final isStreaming in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ListView(
                children: [
                  MessageBubble(
                    content: reply,
                    isUser: false,
                    isStreaming: isStreaming,
                    onCopy: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('read-aloud shows pause while speaking and play while paused',
      (tester) async {
    Widget bubble({required bool speaking, required bool paused}) {
      return MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'hello',
            isUser: false,
            isStreaming: false,
            onReadAloud: () {},
            onStopReadAloud: () {},
            isSpeaking: speaking,
            isPaused: paused,
          ),
        ),
      );
    }

    await tester.pumpWidget(bubble(speaking: true, paused: false));
    expect(
        _glyph(PrismGlyph.pause),
        findsOneWidget);
    expect(
        _glyph(PrismGlyph.stop),
        findsOneWidget);

    await tester.pumpWidget(bubble(speaking: false, paused: true));
    expect(
        _glyph(PrismGlyph.play),
        findsOneWidget);
    expect(
        _glyph(PrismGlyph.stop),
        findsOneWidget);
  });

  test('reply stats label uses model-call speed and the whole wait', () {
    final both = replyStats(
      tokenCount: 5,
      totalDurationMs: 5000,
      timeToFirstTokenMs: 1000,
      replyWaitMs: 8000,
    );
    expect(both?.speed, '1.0 tok/s');
    expect(both?.time, '8.0 s');
    final one = replyStats(
      tokenCount: 1,
      totalDurationMs: 5000,
      timeToFirstTokenMs: 1000,
      replyWaitMs: 5000,
    );
    expect(one?.speed, isNull);
    expect(one?.time, '5.0 s');
    expect(
      replyStats(
        tokenCount: null,
        totalDurationMs: null,
        timeToFirstTokenMs: null,
      ),
      isNull,
    );
  });
}

Finder _glyph(PrismGlyph glyph) => find.byWidgetPredicate(
    (widget) => widget is PrismIcon && widget.glyph == glyph);
