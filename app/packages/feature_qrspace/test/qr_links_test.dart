import 'package:feature_qrspace/feature_qrspace.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('roomJoinLink', () {
    test('builds and normalises the invite deep link', () {
      expect(roomJoinLink('abc234'), 'thenavigator://join/ABC234');
      expect(roomJoinLink(' ABC234 '), 'thenavigator://join/ABC234');
    });
  });

  group('parseRideCode', () {
    test('accepts bare 6-character codes in any case', () {
      expect(parseRideCode('ABC234'), 'ABC234');
      expect(parseRideCode('  ride42 '), 'RIDE42');
    });

    test('parses the canonical invite link', () {
      expect(parseRideCode('thenavigator://join/abc234'), 'ABC234');
      expect(parseRideCode('thenavigator:///join/ABC234'), 'ABC234');
    });

    test('parses web join links', () {
      expect(parseRideCode('https://thenavigator.app/join/ABC234'), 'ABC234');
      expect(parseRideCode('https://example.com/join/ABC234'), 'ABC234');
    });

    test('rejects payloads that are not ride invites', () {
      expect(parseRideCode(''), isNull);
      expect(parseRideCode('hello world'), isNull);
      expect(parseRideCode('ABC12'), isNull);
      expect(parseRideCode('ABC1234'), isNull);
      expect(parseRideCode('https://example.com/about/ABC234'), isNull);
      expect(parseRideCode('thenavigator://join/too-long-code'), isNull);
    });

    test('round-trips the generated link', () {
      final link = roomJoinLink('m3sbmf');
      expect(parseRideCode(link), 'M3SBMF');
    });
  });

  test('isValidRoomCode checks the 6-character alphabet', () {
    expect(isValidRoomCode('ABC234'), isTrue);
    expect(isValidRoomCode('abc234'), isTrue);
    expect(isValidRoomCode('ABC-23'), isFalse);
    expect(isValidRoomCode('ABC23'), isFalse);
  });
}
