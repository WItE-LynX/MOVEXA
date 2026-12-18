import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/downloads/download_service.dart';

Uint8List _hex(String value) {
  final Uint8List out = Uint8List(value.length ~/ 2);
  for (int index = 0; index < out.length; index++) {
    out[index] =
        int.parse(value.substring(index * 2, index * 2 + 2), radix: 16);
  }
  return out;
}

void main() {
  group('hlsAesCbcDecrypt', () {
    // AES-128-CBC, PKCS7, key 00..0f, zero IV, plaintext "MOVEXA HLS TEST!".
    final Uint8List key = _hex('000102030405060708090a0b0c0d0e0f');
    final Uint8List iv = Uint8List(16);
    final Uint8List cipher = _hex(
      '3d3b5c7b6b357ec6721a83110bd8bf30'
      '0e5f4ce787c40cb32e0423358a8d796f',
    );

    test('decrypts and strips PKCS7 padding', () {
      final Uint8List clear = hlsAesCbcDecrypt(cipher, key, iv);
      expect(String.fromCharCodes(clear), 'MOVEXA HLS TEST!');
    });

    test('leaves non-block-aligned data untouched', () {
      final Uint8List raw = Uint8List.fromList(<int>[1, 2, 3, 4, 5]);
      expect(hlsAesCbcDecrypt(raw, key, iv), same(raw));
    });
  });

  group('hlsSeqIv', () {
    test('zero sequence is an all-zero IV', () {
      expect(hlsSeqIv(0), Uint8List(16));
    });

    test('encodes the sequence as a big-endian 128-bit number', () {
      final Uint8List iv = hlsSeqIv(0x010203);
      expect(iv.sublist(13), <int>[0x01, 0x02, 0x03]);
      expect(iv.sublist(0, 13), everyElement(0));
    });
  });

  group('hlsParseHexIv', () {
    test('accepts 32 hex digits with an optional 0x prefix', () {
      expect(
        hlsParseHexIv('0x000102030405060708090A0B0C0D0E0F'),
        _hex('000102030405060708090a0b0c0d0e0f'),
      );
    });

    test('rejects malformed values', () {
      expect(hlsParseHexIv('0x1234'), isNull);
      expect(hlsParseHexIv('zz0102030405060708090a0b0c0d0e0f'), isNull);
    });
  });

  group('hlsStripToTsSync', () {
    test('returns a clean segment unchanged', () {
      final Uint8List clean = Uint8List(188 * 4);
      clean[0] = 0x47;
      clean[188] = 0x47;
      clean[376] = 0x47;
      expect(hlsStripToTsSync(clean), same(clean));
    });

    test('drops a decoy prefix before the first aligned packet', () {
      const int prefix = 37;
      final Uint8List dirty = Uint8List(prefix + 188 * 3);
      for (int index = 0; index < 3; index++) {
        dirty[prefix + index * 188] = 0x47;
      }
      final Uint8List trimmed = hlsStripToTsSync(dirty);
      expect(trimmed.length, 188 * 3);
      expect(trimmed[0], 0x47);
      expect(trimmed[188], 0x47);
    });

    test('does not touch very short data', () {
      final Uint8List tiny = Uint8List.fromList(<int>[0x47, 0x00]);
      expect(hlsStripToTsSync(tiny), same(tiny));
    });
  });

  group('DownloadTask labels', () {
    DownloadTask task({required bool hls, required bool dash}) {
      return DownloadTask(
        id: 'task-1',
        name: 'Show · Episode 1',
        url: 'https://cdn.example.com/index.mpd',
        provider: 'MovieBox',
        isHls: hls,
        isDash: dash,
      );
    }

    test('downloading HLS/DASH shows real MB and remaining time', () {
      DateTime twoMinutesAgo() =>
          DateTime.now().subtract(const Duration(minutes: 2));
      final DownloadTask hls = task(hls: true, dash: false)
        ..status = DownloadStatus.downloading
        ..receivedBytes = 25
        ..downloadedBytes = 5 * 1024 * 1024
        ..totalBytes = 581
        ..startedAt = twoMinutesAgo();
      final DownloadTask dash = task(hls: false, dash: true)
        ..status = DownloadStatus.downloading
        ..receivedBytes = 25
        ..downloadedBytes = 5 * 1024 * 1024
        ..totalBytes = 581
        ..startedAt = twoMinutesAgo();
      expect(hls.sizeLabel, '5.0 MB');
      expect(dash.sizeLabel, '5.0 MB');
      for (final DownloadTask task in <DownloadTask>[hls, dash]) {
        expect(task.statusLabel, startsWith('Downloading'));
        expect(task.statusLabel, contains('min left'));
        expect(task.statusLabel, isNot(contains('segments')));
        expect(task.remainingTime, isNotNull);
      }
    });

    test('no fake size or time before the first segment', () {
      final DownloadTask dash = task(hls: false, dash: true)
        ..status = DownloadStatus.downloading
        ..receivedBytes = 0
        ..totalBytes = 581;
      expect(dash.sizeLabel, '—');
      expect(dash.statusLabel, 'Downloading');
      expect(dash.remainingTime, isNull);
    });

    test('a completed folder reports its real byte size', () {
      final DownloadTask dash = task(hls: false, dash: true)
        ..status = DownloadStatus.completed
        ..receivedBytes = 76 * 1024 * 1024
        ..totalBytes = 76 * 1024 * 1024;
      expect(dash.sizeLabel, '76.0 MB');
      expect(dash.statusLabel, 'Downloaded · 76.0 MB');
    });

    test('a failed DASH task keeps its partial MB and error', () {
      final DownloadTask dash = task(hls: false, dash: true)
        ..status = DownloadStatus.failed
        ..downloadedBytes = 132 * 1024 * 1024
        ..totalBytes = 200 * 1024 * 1024
        ..error = 'Could not finish Episode 1 (132.0 MB saved).';
      expect(dash.sizeLabel, '132.0 MB');
      expect(dash.statusLabel, contains('132.0 MB saved'));
    });
  });
}
