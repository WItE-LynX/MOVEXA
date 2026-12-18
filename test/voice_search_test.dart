import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/services/voice_search.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('com.lynxd.movexa/speech');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('returns the recognised phrase', () async {
    String? called;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      called = call.method;
      return '  mob psycho  ';
    });

    final VoiceSearchResult result = await VoiceSearch.listen();

    expect(called, 'listen');
    expect(result.hasText, isTrue);
    expect(result.text, 'mob psycho');
    expect(result.error, isNull);
  });

  test('maps native failures to user-facing codes', () async {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      throw PlatformException(code: 'permission_denied');
    });
    expect(
      (await VoiceSearch.listen()).error,
      VoiceSearchError.permissionDenied,
    );

    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      throw PlatformException(code: 'no_match');
    });
    expect((await VoiceSearch.listen()).error, VoiceSearchError.noMatch);
  });

  test('an empty transcript is a no-match, not a query', () async {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async => '  ');
    final VoiceSearchResult result = await VoiceSearch.listen();
    expect(result.hasText, isFalse);
    expect(result.error, VoiceSearchError.noMatch);
  });

  test('a missing native bridge reports unavailable', () async {
    expect(await VoiceSearch.isAvailable(), isFalse);
    expect(
      (await VoiceSearch.listen()).error,
      VoiceSearchError.unavailable,
    );
  });
}
