import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vietnam_trekking_mobile/core/services/location_service.dart';
import 'package:vietnam_trekking_mobile/core/services/trekking_catalog_service.dart';
import 'package:vietnam_trekking_mobile/features/journey/data/models/journey_model.dart';
import 'package:vietnam_trekking_mobile/features/journey/data/models/milestone_model.dart';
import 'package:vietnam_trekking_mobile/features/journey/data/models/review_model.dart';
import 'package:vietnam_trekking_mobile/features/journey/data/repositories/journey_repository.dart';
import 'package:vietnam_trekking_mobile/features/journey/viewmodels/create_new_journey_viewmodel.dart';
import 'package:vietnam_trekking_mobile/features/journey/viewmodels/milestone_checkin_viewmodel.dart';
import 'package:vietnam_trekking_mobile/features/journey/viewmodels/review_viewmodel.dart';
import 'package:vietnam_trekking_mobile/features/route/data/models/route_model.dart';

final _route = RouteModel.fromJson({
  'trekkingRouteId': 'r1',
  'trekkingPlaceId': 'place-001',
  'name': 'Fansipan Tram Ton',
});

JourneyModel _journey(JourneyStatus status) => JourneyModel(
  journeyId: 'jrn-001',
  name: 'Chinh phuc Fansipan',
  route: _route,
  userId: 'owner',
  status: status,
);

class _Catalog extends Fake implements TrekkingCatalogService {
  final creations = <Map<String, dynamic>>[];
  int checkIns = 0;
  @override
  Future<JourneyModel> createJourney(
    Map<String, dynamic> body,
    RouteModel route,
  ) async {
    creations.add(body);
    return _journey(JourneyStatus.planned);
  }

  @override
  Future<Map<String, dynamic>> checkIn(
    String journeyId,
    Map<String, dynamic> body,
  ) async {
    checkIns++;
    return {};
  }
}

class _Reviews extends Fake implements JourneyRepository {
  bool fail = false;
  @override
  Future<ReviewModel> createReview(
    String placeId,
    CreateReviewRequest request,
  ) async {
    if (fail) throw StateError('Review failed');
    return ReviewModel(
      reviewId: 'review',
      placeId: placeId,
      rating: request.rating,
    );
  }
}

class _Location extends LocationService {
  @override
  Future<Position> currentPosition() async => position!;
}

void main() {
  group('FN07 CreateNewJourneyViewModel.submit', () {
    const invalid =
        'Kiểm tra ngày bắt đầu, ngày kết thúc và số người tham gia (ít nhất 1).';
    void check(
      String label, {
      String name = 'Chinh phuc Fansipan',
      String start = '15/12/2026',
      String end = '17/12/2026',
      String count = '4',
      bool selectRoute = true,
      String? error,
      bool doubleTap = false,
    }) {
      test(label, () async {
        final catalog = _Catalog();
        final vm = CreateNewJourneyViewModel(catalog: catalog, autoLoad: false);
        addTearDown(vm.dispose);
        if (selectRoute) vm.setRoute(_route);
        vm.journeyNameController.text = name;
        vm.startedAtController.text = start;
        vm.completedAtController.text = end;
        vm.participantCountController.text = count;
        final first = vm.submit();
        if (doubleTap) {
          expect(vm.isLoading, isTrue);
          expect(await vm.submit(), isNull);
        }
        final result = await first;
        expect(vm.error, error);
        expect(vm.isLoading, isFalse);
        if (error != null) {
          expect(result, isNull);
          expect(catalog.creations, isEmpty);
          return;
        }
        expect(result?.journeyId, 'jrn-001');
        final body = catalog.creations.single;
        expect(body['name'], name.trim().isEmpty ? 'Fansipan Tram Ton' : name);
        expect(body['trekkingRouteId'], 'r1');
        expect(body['participantCount'], int.parse(count));
        expect(
          body['plannedStartAt'],
          DateTime(2026, 12, 15).toUtc().toIso8601String(),
        );
        expect(
          body['plannedEndAt'],
          DateTime(2026, 12, end == start ? 15 : 17).toUtc().toIso8601String(),
        );
      });
    }

    check('UTCID01 Tạo hành trình cho 4 người');
    check('UTCID02 Dùng tên cung đường', name: '   ');
    check('UTCID03 Đi trong ngày cho 1 người', end: '15/12/2026', count: '1');
    check('UTCID04 Không có người tham gia', count: '0', error: invalid);
    check(
      'UTCID05 Kết thúc trước khi bắt đầu',
      end: '14/12/2026',
      error: invalid,
    );
    check(
      'UTCID06 Chưa chọn cung đường',
      selectRoute: false,
      error: 'Vui lòng chọn địa điểm rồi chọn cung đường.',
    );
    check(
      'UTCID07 Ngày 31 tháng 2',
      start: '31/02/2026',
      end: '02/03/2026',
      error: invalid,
    );
    check(
      'UTCID08 Sai định dạng ngày',
      start: '2026-12-15',
      end: '2026-12-17',
      error: invalid,
    );
    check('UTCID09 Số người âm', count: '-2', error: invalid);
    check('UTCID10 Số người chứa chữ', count: 'abc', error: invalid);
    check('UTCID11 Chặn tạo hai lần', doubleTap: true);
  });

  group('FN08 ReviewViewModel.canSubmit', () {
    ReviewModel existing({bool deleted = false, int edits = 0}) => ReviewModel(
      reviewId: 'review',
      placeId: 'place-001',
      rating: 5,
      deleted: deleted,
      editCount: edits,
    );
    void check(
      String label,
      bool allowed, {
      int rating = 5,
      ReviewModel? review,
      ReviewSubmitState state = ReviewSubmitState.idle,
    }) {
      test(label, () async {
        final repo = _Reviews()..fail = state == ReviewSubmitState.error;
        final vm = ReviewViewModel(
          placeId: 'place-001',
          existingReview: review,
          repo: repo,
        );
        addTearDown(vm.dispose);
        vm.setRating(rating);
        final pending = state == ReviewSubmitState.idle ? null : vm.submit();
        if (state != ReviewSubmitState.submitting) await pending;
        expect(vm.state, state);
        expect(vm.canSubmit, allowed);
        if (state == ReviewSubmitState.submitting) await pending;
      });
    }

    check('UTCID01 Đánh giá mới 5 sao', true);
    check('UTCID02 Sửa lần đầu', true, review: existing());
    check('UTCID03 Một sao', true, rating: 1);
    check('UTCID04 Chưa chọn sao', false, rating: 0);
    check('UTCID05 Đã sửa một lần', false, review: existing(edits: 1));
    check('UTCID06 Đã xóa', false, review: existing(deleted: true));
    check('UTCID07 Đang gửi', false, state: ReviewSubmitState.submitting);
    check('UTCID08 Đã gửi thành công', false, state: ReviewSubmitState.success);
    check('UTCID09 Cho gửi lại sau lỗi', true, state: ReviewSubmitState.error);
  });

  group('FN10 MilestoneCheckinViewModel.canCheckIn', () {
    void check(
      String label,
      bool allowed, {
      int? meters = 10,
      double accuracy = 10,
      JourneyStatus status = JourneyStatus.active,
      bool checked = false,
      bool permission = true,
      bool enabled = true,
      String? error,
      bool lostFix = false,
      bool doubleTap = false,
    }) {
      test(label, () async {
        final location = _Location()
          ..permission = permission
              ? LocationPermission.whileInUse
              : LocationPermission.denied
          ..serviceEnabled = enabled
          ..error = error
          ..position = meters == null
              ? null
              : Position(
                  latitude: meters / 111195,
                  longitude: 0,
                  timestamp: DateTime.utc(2026, 12, 15),
                  accuracy: accuracy,
                  altitude: 0,
                  altitudeAccuracy: 0,
                  heading: 0,
                  headingAccuracy: 0,
                  speed: 0,
                  speedAccuracy: 0,
                );
        addTearDown(location.dispose);
        final catalog = _Catalog();
        final vm = MilestoneCheckinViewModel(
          milestone: MilestoneModel(
            id: 'm1',
            checkinRadiusMeters: 50,
            isCheckedIn: checked,
          ),
          journey: _journey(status),
          locationService: location,
          api: catalog,
        );
        addTearDown(vm.dispose);
        expect(vm.distanceMeters, meters);
        // The last distance is cached until the next location notification.
        if (lostFix) location.position = null;
        final pending = doubleTap ? vm.checkIn() : null;
        expect(vm.isLoading, doubleTap);
        expect(vm.canCheckIn, allowed);
        if (pending != null) {
          expect(await vm.checkIn(), isFalse);
          expect(await pending, isTrue);
          expect(catalog.checkIns, 1);
        }
      });
    }

    check('UTCID01 Trong bán kính', true);
    check('UTCID02 Đúng 50 m', true, meters: 50);
    check('UTCID03 Cách 51 m', false, meters: 51);
    check('UTCID04 Sai số 50 m', true, accuracy: 50);
    check('UTCID05 Sai số 50,1 m', false, accuracy: 50.1);
    check('UTCID06 Tạm dừng hành trình', false, status: JourneyStatus.paused);
    check('UTCID07 Đã check-in', false, checked: true);
    check('UTCID08 Chưa có vị trí', false, meters: null);
    check('UTCID09 Chưa cấp quyền', false, permission: false);
    check('UTCID10 GPS tắt', false, enabled: false);
    check('UTCID11 Lỗi GPS', false, error: 'GPS error');
    check('UTCID12 Mất vị trí sau khi đã đo khoảng cách', false, lostFix: true);
    check('UTCID13 Chặn check-in hai lần', false, doubleTap: true);
  });
}
