import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:trainer_core/src/training/domain/services/speech_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
    test(
      '$platform probes speech silently and requests it on demand',
      () async {
        debugDefaultTargetPlatformOverride = platform;
        final calls = <String>[];
        var authorized = false;
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'has_permission':
              return authorized;
            case 'initialize':
              authorized = true;
              return true;
            case 'locales':
              return ['en_US:English'];
            case 'listen':
              expect(call.arguments, containsPair('localeId', 'en_US'));
              expect(call.arguments, containsPair('listenFor', 8000));
              expect(call.arguments, containsPair('pauseFor', 3000));
              expect(
                call.arguments,
                containsPair('listenMode', ListenMode.search.index),
              );
              expect(call.arguments, containsPair('partialResults', false));
              return false;
            default:
              throw StateError('Unexpected speech call: ${call.method}');
          }
        });
        final service = SpeechService(speech: SpeechToText.withMethodChannel());

        final probe = await service.initialize(
          onError: (_) {},
          onStatus: (_) {},
          requestPermission: false,
        );
        expect(probe.ready, isFalse);
        expect(calls, ['has_permission']);

        final explicit = await service.initialize(
          onError: (_) {},
          onStatus: (_) {},
        );
        expect(explicit.ready, isTrue);
        expect(explicit.locales.single.localeId, 'en_US');
        expect(calls, [
          'has_permission',
          'initialize',
          'has_permission',
          'locales',
        ]);

        await service.listen(
          onResult: (_) {},
          onSoundLevelChange: (_) {},
          listenFor: const Duration(seconds: 8),
          pauseFor: const Duration(seconds: 3),
          localeId: 'en_US',
          listenMode: ListenMode.search,
          partialResults: false,
        );
        expect(calls.last, 'listen');
      },
    );
  }
}
