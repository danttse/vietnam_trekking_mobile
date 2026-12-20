# Kiểm thử tự động TrekVN

149 ca kiểm thử thuộc 14 nhóm trong bảng Unit Test Cases v1.2. Mỗi tên test có mã chức năng `FNxx` và mã cột `UTCIDxx` của sheet tương ứng. Ví dụ, `FN10 ... UTCID02` là ca đứng cách cột mốc đúng 50 m trong sheet Function10.

## Chạy demo

Mở terminal trong `Frontend-TrekVN`. Nếu vừa clone dự án, chạy `flutter pub get` trước. Khi máy đã có đủ thư viện, chạy lệnh sau để xem từng ca theo thứ tự trong mỗi file.

```powershell
flutter test --no-pub test/automation --concurrency=1 -r expanded
```

Khi cả bộ đạt, dòng cuối hiển thị `+149: All tests passed!`. Nếu có lỗi, tìm dòng `[E]` rồi xem giá trị mong đợi và giá trị thực tế bên dưới.

Để minh họa điều kiện check-in, mở [journey_view_models_test.dart](journey_view_models_test.dart) và chạy riêng nhóm FN10.

```powershell
flutter test --no-pub test/automation/journey_view_models_test.dart --plain-name FN10 -r expanded
```

So sánh UTCID02 và UTCID03. Với hành trình đang hoạt động và GPS đủ chính xác, app cho phép check-in ở 50 m và chặn ở 51 m. Để chạy riêng một ca, dùng `--name "FN10.*UTCID03"` thay cho `--plain-name FN10`.

## GitHub Actions

Workflow [Flutter automation](../../.github/workflows/flutter-ci.yml) chạy khi push lên nhánh bất kỳ và khi mở hoặc cập nhật pull request vào `main` hoặc `develop`. Mỗi lần chạy dùng Flutter 3.47.5 trên Ubuntu, cài thư viện theo `pubspec.lock`, phân tích mã và chạy thư mục `test/automation`.

Vào **Actions → Flutter automation**, chọn commit, mở **TrekVN • FN01–FN14 → Run automation tests**. Tìm mã chức năng như `FN10` rồi xem mã ca `UTCID02`. Các ca chạy tuần tự để mỗi dòng log hiện đúng tên. Khi có ca thất bại, GitHub đánh dấu job màu đỏ.

## Đối chiếu với Excel

| Sheet | Mã | Nội dung | Số ca | File |
| --- | --- | --- | ---: | --- |
| Function1 | FN01 | Khoảng cách GPS | 8 | [journey_track](journey_track_test.dart) |
| Function2 | FN02 | Lọc điểm GPS | 15 | [journey_track](journey_track_test.dart) |
| Function3 | FN03 | Mã hóa polyline | 6 | [journey_track](journey_track_test.dart) |
| Function4 | FN04 | Giải mã polyline | 9 | [journey_track](journey_track_test.dart) |
| Function5 | FN05 | Thống kê hành trình | 10 | [journey_track](journey_track_test.dart) |
| Function6 | FN06 | Đường dẫn khi giải nén bản đồ | 9 | [offline_map](offline_map_test.dart) |
| Function7 | FN07 | Tạo hành trình | 11 | [journey_view_models](journey_view_models_test.dart) |
| Function8 | FN08 | Gửi và sửa đánh giá | 9 | [journey_view_models](journey_view_models_test.dart) |
| Function9 | FN09 | Đăng nhập | 12 | [auth](auth_test.dart) |
| Function10 | FN10 | Điều kiện check-in | 13 | [journey_view_models](journey_view_models_test.dart) |
| Function11 | FN11 | Đăng ký | 15 | [auth](auth_test.dart) |
| Function12 | FN12 | Đặt lại mật khẩu | 10 | [auth](auth_test.dart) |
| Function13 | FN13 | Đổi mật khẩu | 9 | [auth](auth_test.dart) |
| Function14 | FN14 | Đề xuất địa điểm | 13 | [suggest_place](suggest_place_test.dart) |

## Phạm vi

Các test gọi hàm và ViewModel của app. GPS, API và kho token dùng dữ liệu giả. FN14 thực hiện ghi, đọc và đồng bộ qua SQLite trong bộ nhớ với phản hồi HTTP giả lập. Bộ test chạy trên máy phát triển và không cần thiết bị, tài khoản hay backend. Các ca được viết trực tiếp trong Dart. Khi bảng Excel thay đổi, cần cập nhật dữ liệu kiểm thử tương ứng.

Hai chi tiết được đối chiếu theo phiên bản frontend hiện tại.

- FN06 dùng đường dẫn theo hệ điều hành và kiểm tra thông báo `FormatException` bằng tiếng Việt. Bảng mô tả đường dẫn POSIX và thông báo tiếng Anh.
- FN14 kiểm tra yêu cầu tạo mới qua `POST /contributions/places`. Bảng ghi `POST /contributions`. Ca gửi lại kiểm tra `POST /contributions/me/c-001/resubmit` và thứ tự tọa độ GeoJSON là kinh độ rồi vĩ độ.
