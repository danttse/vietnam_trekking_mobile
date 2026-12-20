import 'package:flutter_test/flutter_test.dart';
import 'package:vietnam_trekking_mobile/core/database/models/track_point.dart';
import 'package:vietnam_trekking_mobile/core/services/journey_track.dart';

final _start = DateTime.utc(2026, 12, 15, 10);

TrackPoint _point(
  double lat,
  double lng, {
  int seconds = 0,
  double accuracy = 10,
  double? altitude,
}) => TrackPoint(
  localJourneyId: 'jrn-001',
  latitude: lat,
  longitude: lng,
  recordedAt: _start.add(Duration(seconds: seconds)),
  accuracy: accuracy,
  altitude: altitude,
);

void main() {
  final summit = _point(22.3033, 103.775);
  final origin = _point(0, 0);

  group('FN01 JourneyTrack.distance', () {
    void check(String label, TrackPoint a, TrackPoint b, Matcher expected) {
      test(label, () => expect(JourneyTrack.distance(a, b), expected));
    }

    check(
      'UTCID01 Đi về phía Bắc',
      summit,
      _point(22.3042, 103.775),
      closeTo(100.08, 1),
    );
    check(
      'UTCID02 Đà Lạt đến TP.HCM',
      _point(11.9404, 108.4583),
      _point(10.8231, 106.6297),
      closeTo(234876, 1),
    );
    check('UTCID03 Trùng vị trí', summit, summit, equals(0));
    check(
      'UTCID04 Hai điểm đối cực',
      origin,
      _point(0, 180),
      closeTo(20015086.8, 0.1),
    );
    check(
      'UTCID05 Xích đạo đến Bắc Cực',
      origin,
      _point(90, 0),
      closeTo(10007543.4, 0.1),
    );
    check(
      'UTCID06 Qua kinh tuyến 180°',
      _point(0, 179.999),
      _point(0, -179.999),
      closeTo(222.4, 0.1),
    );
    check('UTCID07 Vĩ độ NaN', _point(double.nan, 103.775), summit, isNaN);
    check(
      'UTCID08 Vĩ độ vô cực',
      _point(double.infinity, 103.775),
      summit,
      isNaN,
    );
  });

  group('FN02 JourneyTrack.accepts', () {
    void check(
      String label,
      bool accepted, {
      double lat = 22.3033,
      double lng = 103.775,
      double accuracy = 10,
      int age = 2,
      int seconds = 10,
      TrackPoint? previous,
    }) {
      test(label, () {
        final fix = _point(lat, lng, seconds: seconds, accuracy: accuracy);
        final now = fix.recordedAt.add(Duration(seconds: age));
        expect(JourneyTrack.accepts(fix, previous, now), accepted);
      });
    }

    check('UTCID01 Điểm đầu tiên', true, lat: 22.3035);
    check('UTCID02 Dịch chuyển 22 m', true, lat: 22.3035, previous: summit);
    check('UTCID03 Tọa độ biên', true, lat: 90, lng: -180);
    check('UTCID04 Sai số 50 m', true, accuracy: 50);
    check('UTCID05 GPS cũ 30 giây', true, age: 30);
    check('UTCID06 Vừa đủ 5 m', true, lat: 22.303345, previous: summit);
    check('UTCID07 Dưới 5 m', false, lat: 22.303344, previous: summit);
    check('UTCID08 Ngay dưới 10 m/s', true, lat: 22.3041993, previous: summit);
    check('UTCID09 Vĩ độ quá 90°', false, lat: 90.1);
    check('UTCID10 Kinh độ quá 180°', false, lng: 180.1);
    check('UTCID11 Sai số âm', false, accuracy: -1);
    check('UTCID12 Sai số 50,1 m', false, accuracy: 50.1);
    check('UTCID13 GPS cũ 31 giây', false, age: 31);
    check(
      'UTCID14 Trùng thời điểm',
      false,
      lat: 22.30348,
      seconds: 0,
      previous: summit,
    );
    check(
      'UTCID15 Nhảy vị trí 10,5 m/s',
      false,
      lat: 22.3042443,
      previous: summit,
    );
  });

  const google = '_p~iF~ps|U_ulLnnqC_mqNvxq`@';
  const vietnam = 'sbcgCwpkxRkCgE';
  const extremes = '~bidP~fsia@_gsia@_ogtcA';
  final reference = [
    _point(38.5, -120.2),
    _point(40.7, -120.95),
    _point(43.252, -126.453),
  ];
  final trail = [summit, _point(22.304, 103.776)];
  final poles = [_point(-90, -180), _point(90, 180)];

  group('FN03 JourneyTrack.encode', () {
    void check(String label, List<TrackPoint> points, String encoded) {
      test(label, () => expect(JourneyTrack.encode(points), encoded));
    }

    check('UTCID01 Mẫu Google', reference, google);
    check('UTCID02 Cung đường Việt Nam', trail, vietnam);
    check('UTCID03 Danh sách rỗng', [], '');
    check('UTCID04 Gốc tọa độ', [origin], '??');
    check('UTCID05 Tọa độ biên', poles, extremes);
    check('UTCID06 Hai điểm trùng nhau', [summit, summit], 'sbcgCwpkxR??');
  });

  group('FN04 JourneyTrack.decode', () {
    void check(
      String label,
      String encoded, [
      List<TrackPoint> expected = const [],
    ]) {
      test(label, () {
        final points = JourneyTrack.decode(encoded, 'jrn-001');
        expect(points, hasLength(expected.length));
        for (final (i, point) in points.indexed) {
          expect(point.localJourneyId, 'jrn-001');
          expect(point.latitude, expected[i].latitude);
          expect(point.longitude, expected[i].longitude);
        }
      });
    }

    check('UTCID01 Mẫu Google', google, reference);
    check('UTCID02 Cung đường Việt Nam', vietnam, trail);
    check('UTCID03 Chuỗi rỗng', '');
    check('UTCID04 Tọa độ biên', extremes, poles);
    check('UTCID05 Chuỗi bị cắt', '_p~iF~ps|');
    check('UTCID06 Mã ký tự dưới 63', 'abc!@#');
    check('UTCID07 Mã ký tự trên 126', 'Đ?');
    check('UTCID08 Quá nhiều byte tiếp nối', '~~~~~~~~');
    check('UTCID09 Vĩ độ 91°', '_mljP?');
  });

  group('FN05 JourneyTrack.completionBody', () {
    void check(
      String label,
      List<double?> heights, {
      int gap = 10,
      required double meters,
      required int duration,
      required double gain,
      required double maxAltitude,
    }) {
      test(label, () {
        final points = [
          for (final (i, height) in heights.indexed)
            _point(
              22.3033 + 0.0009 * i,
              103.775,
              seconds: gap * i,
              altitude: height,
            ),
        ];
        final body = JourneyTrack.completionBody(points);
        expect(body['track']['encodedPolyline'], JourneyTrack.encode(points));
        final stats = body['statistics'];
        expect(stats['durationSeconds'], duration);
        expect(stats['distanceMeters'], closeTo(meters, 0.01));
        expect(
          stats['averageSpeed'],
          closeTo(duration == 0 ? 0 : meters / duration, 0.001),
        );
        expect(stats['elevationGain'], closeTo(gain, 1e-9));
        expect(stats['maxAltitude'], maxAltitude);
      });
    }

    check(
      'UTCID01 Leo dốc',
      [100, 150, 220],
      meters: 200.15,
      duration: 20,
      gain: 120,
      maxAltitude: 220,
    );
    check(
      'UTCID02 Bỏ qua đoạn xuống dốc',
      [100, 160, 130, 250],
      meters: 300.23,
      duration: 30,
      gain: 180,
      maxAltitude: 250,
    );
    check(
      'UTCID03 Cách 120 giây',
      [100, 100],
      gap: 120,
      meters: 100.08,
      duration: 120,
      gain: 0,
      maxAltitude: 100,
    );
    check(
      'UTCID04 Mất tín hiệu 121 giây',
      [100, 100],
      gap: 121,
      meters: 0,
      duration: 0,
      gain: 0,
      maxAltitude: 100,
    );
    check(
      'UTCID05 Lọc nhiễu 3 m',
      [100, 103],
      meters: 100.08,
      duration: 10,
      gain: 0,
      maxAltitude: 103,
    );
    check(
      'UTCID06 Tính độ cao tăng 3,1 m',
      [100, 103.1],
      meters: 100.08,
      duration: 10,
      gain: 3.1,
      maxAltitude: 103.1,
    );
    test(
      'UTCID07 Một điểm',
      () => expect(
        JourneyTrack.completionBody([_point(22.3033, 103.775, altitude: 100)]),
        isEmpty,
      ),
    );
    test(
      'UTCID08 Không có điểm',
      () => expect(JourneyTrack.completionBody([]), isEmpty),
    );
    check(
      'UTCID09 Cùng thời điểm',
      [100, 100],
      gap: 0,
      meters: 0,
      duration: 0,
      gain: 0,
      maxAltitude: 100,
    );
    check(
      'UTCID10 Thiếu độ cao ở giữa',
      [100, null, 150],
      meters: 200.15,
      duration: 20,
      gain: 0,
      maxAltitude: 150,
    );
  });
}
