import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:vietnam_trekking_mobile/features/offline_map/data/offline_package_installer.dart';

void main() {
  group('FN06 OfflinePackageInstaller.safePath', () {
    final root = p.absolute('data', 'offline_maps', 'place_01');
    for (final (label, entry, expected) in [
      ('UTCID01 Tệp tại thư mục gốc', 'manifest.json', 'manifest.json'),
      (
        'UTCID02 Tệp trong thư mục con',
        'layers/base.mbtiles',
        p.join('layers', 'base.mbtiles'),
      ),
      ('UTCID03 Chuẩn hóa đường dẫn', './manifest.json', 'manifest.json'),
    ]) {
      test(
        label,
        () => expect(
          OfflinePackageInstaller.safePath(root, entry),
          p.join(root, expected),
        ),
      );
    }
    for (final (label, entry) in [
      ('UTCID04 Tên rỗng', ''),
      ('UTCID05 Dấu gạch chéo ngược', r'layers\base.mbtiles'),
      ('UTCID06 Đường dẫn tuyệt đối', '/etc/passwd'),
      ('UTCID07 Thư mục cha', '../escape.txt'),
      ('UTCID08 Thoát khỏi thư mục con', 'layers/../../secret.db'),
      ('UTCID09 Ký hiệu ổ đĩa', 'C:manifest.json'),
    ]) {
      test(
        label,
        () => expect(
          () => OfflinePackageInstaller.safePath(root, entry),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              'Đường dẫn trong gói bản đồ không hợp lệ.',
            ),
          ),
        ),
      );
    }
  });
}
