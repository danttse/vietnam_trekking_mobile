import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vietnam_trekking_mobile/core/database/database_helper.dart';
import 'package:vietnam_trekking_mobile/core/services/offline_store.dart';
import 'package:vietnam_trekking_mobile/core/services/trekking_upload_service.dart';
import 'package:vietnam_trekking_mobile/core/services/user_api_service.dart';
import 'package:vietnam_trekking_mobile/features/journey/data/models/contribution_model.dart';
import 'package:vietnam_trekking_mobile/features/profile/view_models/suggest_place_viewmodel.dart';

class _Api extends Fake implements UserApiService {
  @override
  final trekking = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  @override
  Future<Map<String, dynamic>> getProvinceVisits() async => {
    'provinces': [
      {'name': 'Lâm Đồng', 'provinceId': 'prov-68'},
    ],
  };
}

class _Uploads extends Fake implements TrekkingUploadService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  group('FN14 SuggestPlaceViewModel.submit', () {
    void check(
      String label,
      bool valid, {
      String name = 'Ta Nang - Phan Dung',
      String description = 'Tuyen trekking dep nhat Viet Nam',
      String province = 'Lâm Đồng',
      String gps = '11.5640, 108.5320',
      List<double> coordinates = const [108.532, 11.564],
      bool editing = false,
      bool doubleTap = false,
    }) {
      test(label, () async {
        final helper = await DatabaseHelper.openForTesting(
          inMemoryDatabasePath,
        );
        addTearDown(helper.close);
        final db = await helper.database;
        await db.insert('local_user', {'userId': 'owner'});
        final store = OfflineStore(
          databaseHelper: helper,
          ownerProvider: () async => 'owner',
        );
        final api = _Api();
        addTearDown(() => api.trekking.close(force: true));
        final requests = <RequestOptions>[];
        // Capture the outbox before the API response triggers cleanup.
        final queued = <Map<String, Object?>>[];
        api.trekking.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              requests.add(options);
              queued.addAll(await db.query('offline_outbox'));
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'data': {'placeSuggestionId': 'server-1'},
                  },
                ),
              );
            },
          ),
        );
        final vm = SuggestPlaceViewModel(
          api: api,
          offline: store,
          uploads: _Uploads(),
          editingContribution: editing
              ? const ContributionModel(
                  contributionId: 'c-001',
                  type: 'PLACE_SUGGESTION',
                  status: 'NEEDS_EDIT',
                  provinceId: 'prov-68',
                )
              : null,
        );
        addTearDown(vm.dispose);
        final ready = Completer<void>();
        void onLoaded() => ready.complete();
        vm.addListener(onLoaded);
        await ready.future;
        vm.removeListener(onLoaded);
        expect(vm.provinces, ['Lâm Đồng']);
        vm.placeNameController.text = name;
        vm.descriptionController.text = description;
        vm.gpsController.text = gps;
        vm.setProvince(province);
        final first = vm.submit();
        if (doubleTap) {
          expect(vm.isLoading, isTrue);
          expect(await vm.submit(), isFalse);
          expect(vm.error, isNull);
        }
        expect(await first, valid, reason: vm.error);
        expect(vm.isLoading, isFalse);
        final rows = await db.query('local_contributions');
        expect(await db.query('offline_outbox'), isEmpty);
        if (!valid) {
          expect(
            vm.error,
            'Nhập tên từ 2 ký tự, mô tả từ 10 ký tự, chọn tỉnh và tọa độ dạng vĩ độ, kinh độ.',
          );
          expect(requests, isEmpty);
          expect(rows, isEmpty);
          return;
        }
        expect(vm.error, isNull);
        final request = requests.single;
        expect(request.method, 'POST');
        expect(
          request.path,
          editing
              ? '/contributions/me/c-001/resubmit'
              : '/contributions/places',
        );
        final payload = request.data as Map;
        expect(payload['provinceId'], 'prov-68');
        expect(payload['proposedName'], name);
        expect(payload['description'], description);
        expect(payload['location'], {
          'type': 'Point',
          'coordinates': coordinates,
        });
        if (editing) {
          expect(rows, isEmpty);
          expect(queued, isEmpty);
        } else {
          final id = payload['clientOperationId'];
          expect(id, isNotEmpty);
          expect(queued.single['operationId'], id);
          expect(queued.single['ownerId'], 'owner');
          expect(queued.single['path'], request.path);
          expect(rows.single['localContributionId'], id);
          expect(rows.single['serverContributionId'], 'server-1');
          expect(rows.single['syncStatus'], 'SYNCED');
          expect(jsonDecode(rows.single['payload'] as String), payload);
        }
      });
    }

    check('UTCID01 Tạo đề xuất và đồng bộ SQLite', true);
    check('UTCID02 Gửi lại đề xuất với GeoJSON', true, editing: true);
    check(
      'UTCID03 Tên 2 ký tự và mô tả 10 ký tự',
      true,
      name: 'AB',
      description: '1234567890',
    );
    check('UTCID04 Tên quá ngắn', false, name: 'A', description: '1234567890');
    check(
      'UTCID05 Tọa độ biên',
      true,
      gps: '-90.0, 180.0',
      coordinates: [180, -90],
    );
    check('UTCID06 Vĩ độ quá 90°', false, gps: '90.1, 108.5');
    check(
      'UTCID07 Mô tả 9 ký tự',
      false,
      name: 'Ta Nang',
      description: 'Too short',
    );
    check('UTCID08 Tỉnh không tồn tại', false, province: 'Unknown');
    check('UTCID09 Kinh độ dưới -180°', false, gps: '11.5, -180.1');
    check('UTCID10 Thiếu kinh độ', false, gps: '11.5');
    check('UTCID11 Vĩ độ chứa chữ', false, gps: 'abc, 108.5');
    check('UTCID12 Vĩ độ NaN', false, gps: 'NaN, 108.5');
    check('UTCID13 Chặn gửi hai lần', true, doubleTap: true);
  });
}
