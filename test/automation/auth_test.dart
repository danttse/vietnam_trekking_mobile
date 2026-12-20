import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietnam_trekking_mobile/core/services/token_storage.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/exceptions/auth_exception.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/requests/login_request.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/requests/register_request.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/requests/reset_password_request.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/requests/verify_otp_request.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/responses/auth_response.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/responses/otp_sent_response.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/responses/reset_token_response.dart';
import 'package:vietnam_trekking_mobile/features/auth/data/models/responses/user_dto.dart';
import 'package:vietnam_trekking_mobile/features/auth/repository/auth_repository.dart';
import 'package:vietnam_trekking_mobile/features/auth/view_models/forgot_password_viewmodel.dart';
import 'package:vietnam_trekking_mobile/features/auth/view_models/login_viewmodel.dart';
import 'package:vietnam_trekking_mobile/features/auth/view_models/register_viewmodel.dart';
import 'package:vietnam_trekking_mobile/features/profile/view_models/change_password_viewmodel.dart';

const _email = 'trekker@example.com';
const _mismatch = 'Mật khẩu xác nhận không khớp';

class _Tokens extends Fake implements TokenStorage {
  final saved = <(String, String)>[];
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    saved.add((accessToken, refreshToken));
  }
}

class _Otp extends Fake implements OtpSentResponse {
  @override
  int get secondsUntilExpiry => 300;
}

class _Auth extends Fake implements AuthRepository {
  final logins = <LoginRequest>[];
  final registrations = <RegisterRequest>[];
  final resets = <ResetPasswordRequest>[];
  final changes = <(String, String)>[];
  Exception? failure;
  String token = 'valid-token-123';

  @override
  Future<AuthResponse> login(LoginRequest request) async {
    logins.add(request);
    if (failure != null) throw failure!;
    return const AuthResponse(
      accessToken: 'acc-123',
      refreshToken: 'ref-456',
      user: UserDto(
        userId: '1',
        email: _email,
        displayName: 'An',
        role: 'USER',
        status: 'ACTIVE',
      ),
    );
  }

  @override
  Future<OtpSentResponse> register(RegisterRequest request) async {
    registrations.add(request);
    return _Otp();
  }

  @override
  Future<OtpSentResponse> forgotPassword(String email) async => _Otp();

  @override
  Future<ResetTokenResponse> verifyResetOtp(VerifyOtpRequest request) async =>
      ResetTokenResponse(resetToken: token);

  @override
  Future<void> resetPassword(ResetPasswordRequest request) async {
    resets.add(request);
    if (failure != null) throw failure!;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    changes.add((currentPassword, newPassword));
    if (failure != null) throw failure!;
  }
}

void main() {
  late _Auth repo;
  late _Tokens tokens;
  late List<String?> logs;
  setUp(() {
    repo = _Auth();
    tokens = _Tokens();
    logs = [];
    final original = debugPrint;
    addTearDown(() => debugPrint = original);
    debugPrint = (message, {wrapWidth}) => logs.add(message);
  });

  group('FN09 LoginViewModel.login', () {
    void check(
      String label, {
      String email = _email,
      String password = 'Secret123',
      Exception? failure,
      String? error,
    }) {
      test(label, () async {
        repo.failure = failure;
        final vm = LoginViewModel(repository: repo, tokenStorage: tokens);
        addTearDown(vm.dispose);
        expect(await vm.login(email, password), error == null);
        expect(vm.isLoading, isFalse);
        expect(vm.errorMessage, error);
        if (error != null && failure == null) {
          expect(repo.logins, isEmpty);
        } else {
          expect(repo.logins.single.email, email.trim());
          expect(repo.logins.single.password, password);
        }
        expect(
          tokens.saved,
          error == null ? [('acc-123', 'ref-456')] : isEmpty,
        );
        if (failure == null || failure is AuthException) expect(logs, isEmpty);
      });
    }

    AuthException authError(String code, [String message = '']) =>
        AuthException(errorCode: code, message: message);
    check('UTCID01 Lưu cả hai token');
    check('UTCID02 Bỏ khoảng trắng quanh email', email: '  a@b.co  ');
    check('UTCID03 Thiếu email', email: '   ', error: 'Vui lòng nhập email');
    check(
      'UTCID04 Email thiếu tên miền hợp lệ',
      email: 'invalid-email@domain',
      error: 'Email không hợp lệ',
    );
    check(
      'UTCID05 Thiếu mật khẩu',
      password: '',
      error: 'Vui lòng nhập mật khẩu',
    );
    check(
      'UTCID06 Sai thông tin',
      failure: authError(AuthException.unauthorized),
      error: 'Email hoặc mật khẩu không đúng',
    );
    check(
      'UTCID07 Chưa xác minh',
      failure: authError(AuthException.forbidden, 'Email chưa được xác minh'),
      error: 'Tài khoản chưa được xác minh email',
    );
    check(
      'UTCID08 Tài khoản bị khóa',
      failure: authError(AuthException.forbidden, 'Account suspended'),
      error: 'Tài khoản đã bị khóa',
    );
    check(
      'UTCID09 Mất mạng',
      failure: authError(AuthException.networkError),
      error: 'Không có kết nối mạng. Vui lòng kiểm tra lại',
    );
    check(
      'UTCID10 Hết thời gian',
      failure: authError(AuthException.serverError, 'Request timeout'),
      error: 'Yêu cầu hết thời gian. Vui lòng thử lại',
    );
    check(
      'UTCID11 Lỗi bất ngờ',
      failure: Exception('Unexpected'),
      error: 'Đã có lỗi xảy ra. Vui lòng thử lại',
    );
    check(
      'UTCID12 Lỗi máy chủ',
      failure: authError(AuthException.serverError, 'Internal Server Error'),
      error: 'Internal Server Error',
    );
  });

  group('FN11 RegisterViewModel.register', () {
    const nameError = 'Họ và tên phải từ 2 đến 100 ký tự';
    const passwordError = 'Mật khẩu phải từ 6 đến 128 ký tự';
    // Each DNS label stays within 63 characters.
    String longEmail(int length) =>
        '${'a' * 64}@${'b' * 63}.${'c' * 63}.${'d' * (length - 197)}.com';
    void check(
      String label, {
      String name = 'Nguyen Van A',
      String email = _email,
      String password = 'Password123',
      String? confirm,
      bool agree = true,
      String? error,
    }) {
      test(label, () async {
        final vm = RegisterViewModel(repository: repo, tokenStorage: tokens);
        addTearDown(vm.dispose);
        final ok = await vm.register(
          displayName: name,
          email: email,
          password: password,
          confirmPassword: confirm ?? password,
          agreedToTerms: agree,
        );
        expect(ok, error == null);
        expect(vm.isLoading, isFalse);
        expect(vm.isOtpStep, error == null);
        expect(vm.errorMessage, error);
        expect(vm.savedEmail, error == null ? email.trim() : null);
        expect(tokens.saved, isEmpty);
        if (error != null) {
          expect(repo.registrations, isEmpty);
        } else {
          expect(repo.registrations.single.toJson(), {
            'displayName': name.trim(),
            'email': email.trim(),
            'password': password,
          });
          expect(vm.otpSecondsRemaining, 300);
        }
      });
    }

    check('UTCID01 Chuyển sang OTP');
    check(
      'UTCID02 Tên 2 ký tự và mật khẩu 6 ký tự',
      name: 'An',
      password: '123456',
    );
    check(
      'UTCID03 Tên 100 ký tự và mật khẩu 128 ký tự',
      name: 'N' * 100,
      password: 'p' * 128,
    );
    check('UTCID04 Mật khẩu 5 ký tự', password: '12345', error: passwordError);
    check(
      'UTCID05 Mật khẩu 129 ký tự',
      password: 'p' * 129,
      error: passwordError,
    );
    check(
      'UTCID06 Email 255 ký tự',
      email: longEmail(255),
      error: 'Email không được vượt quá 254 ký tự',
    );
    check(
      'UTCID07 Tên còn 1 ký tự sau khi cắt khoảng trắng',
      name: ' A ',
      error: nameError,
    );
    check('UTCID08 Tên 101 ký tự', name: 'N' * 101, error: nameError);
    check(
      'UTCID09 Thiếu tên miền',
      email: 'invalid-email@',
      error: 'Email không hợp lệ',
    );
    check(
      'UTCID10 Khoảng trắng trong email',
      email: 'user name@test.com',
      error: 'Email không hợp lệ',
    );
    check('UTCID11 Xác nhận sai', confirm: 'Different123', error: _mismatch);
    check('UTCID12 Mật khẩu rỗng', password: '', error: passwordError);
    check('UTCID13 Thiếu xác nhận', confirm: '', error: _mismatch);
    check(
      'UTCID14 Chưa đồng ý điều khoản',
      agree: false,
      error: 'Vui lòng đồng ý với điều khoản dịch vụ',
    );
    check('UTCID15 Email 254 ký tự', email: longEmail(254));
  });

  group('FN12 ForgotPasswordViewModel.resetPassword', () {
    const expired =
        'Phiên đặt lại mật khẩu đã hết hạn. Vui lòng thực hiện lại từ đầu';
    void check(
      String label, {
      String password = 'NewPass123',
      String? confirm,
      bool missing = false,
      Exception? failure,
      String? error,
    }) {
      test(label, () async {
        final vm = ForgotPasswordViewModel(repository: repo);
        addTearDown(vm.dispose);
        if (failure is AuthException) repo.token = 'expired-token';
        expect(await vm.sendForgotPassword(_email), isTrue);
        expect(await vm.verifyResetOtp('123456'), isTrue);
        expect(vm.currentStep, 3);
        // A successful reset consumes the in-memory token while still on step 3.
        if (missing) {
          expect(
            await vm.resetPassword('FirstPass123', 'FirstPass123'),
            isTrue,
          );
          repo.resets.clear();
        }
        repo.failure = failure;
        expect(
          await vm.resetPassword(password, confirm ?? password),
          error == null,
        );
        expect(vm.isLoading, isFalse);
        expect(vm.errorMessage, error);
        if (error == expired) expect(vm.currentStep, 1);
        if (error != null && failure == null) {
          expect(repo.resets, isEmpty);
        } else {
          expect(repo.resets.single.resetToken, repo.token);
          expect(repo.resets.single.newPassword, password);
          if (error == null || error == expired) {
            expect(await vm.resetPassword(password, password), isFalse);
            expect(vm.errorMessage, expired);
            expect(repo.resets, hasLength(1));
          }
        }
        expect(logs, isEmpty);
      });
    }

    check('UTCID01 Xóa token sau khi đặt lại');
    check('UTCID02 Mật khẩu 6 ký tự', password: '123456');
    check('UTCID03 Mật khẩu 128 ký tự', password: 'p' * 128);
    check(
      'UTCID04 Mật khẩu 5 ký tự',
      password: '12345',
      error: 'Mật khẩu phải có ít nhất 6 ký tự',
    );
    check(
      'UTCID05 Mật khẩu 129 ký tự',
      password: 'p' * 129,
      error: 'Mật khẩu không được vượt quá 128 ký tự',
    );
    check(
      'UTCID06 Bỏ trống cả hai ô',
      password: '',
      error: 'Vui lòng nhập đầy đủ mật khẩu mới',
    );
    check('UTCID07 Xác nhận sai', confirm: 'OtherPass123', error: _mismatch);
    check('UTCID08 Thiếu token', missing: true, error: expired);
    check(
      'UTCID09 Token hết hạn',
      failure: const AuthException(
        errorCode: AuthException.unauthorized,
        message: 'Expired',
      ),
      error: expired,
    );
    check(
      'UTCID10 Lỗi máy chủ',
      failure: Exception('Server error'),
      error: 'Đã có lỗi xảy ra. Vui lòng thử lại sau.',
    );
  });

  group('FN13 ChangePasswordViewModel.changePassword', () {
    const missing = 'Vui lòng nhập đầy đủ thông tin';
    const incorrect = 'Current password is incorrect';
    void check(
      String label, {
      String current = 'OldPass123',
      String password = 'NewPass123',
      String? confirm,
      String? error,
      bool rejected = false,
    }) {
      test(label, () async {
        final vm = ChangePasswordViewModel(repository: repo);
        addTearDown(vm.dispose);
        if (rejected) {
          repo.failure = const AuthException(
            errorCode: AuthException.unauthorized,
            message: incorrect,
          );
        }
        final ok = await vm.changePassword(
          currentPassword: current,
          newPassword: password,
          confirmPassword: confirm ?? password,
        );
        expect(ok, error == null);
        expect(vm.isLoading, isFalse);
        expect(vm.errorMessage, error);
        expect(
          repo.changes,
          error == null || rejected ? [(current, password)] : isEmpty,
        );
        expect(
          logs,
          rejected && kDebugMode ? ['[ChangePasswordVM] $incorrect'] : isEmpty,
        );
      });
    }

    check('UTCID01 Đổi thành công');
    check('UTCID02 Mật khẩu mới 6 ký tự', password: '123456');
    check(
      'UTCID03 Mật khẩu mới 5 ký tự',
      password: '12345',
      error: 'Mật khẩu mới phải có ít nhất 6 ký tự',
    );
    check('UTCID04 Thiếu mật khẩu hiện tại', current: '   ', error: missing);
    check('UTCID05 Thiếu mật khẩu mới', password: '   ', error: missing);
    check('UTCID06 Xác nhận sai', confirm: 'Mismatch123', error: _mismatch);
    check(
      'UTCID07 Trùng mật khẩu cũ',
      password: 'OldPass123',
      error: 'Mật khẩu mới phải khác mật khẩu hiện tại',
    );
    check('UTCID08 Thiếu xác nhận', confirm: '', error: missing);
    check(
      'UTCID09 Máy chủ từ chối mật khẩu cũ',
      current: 'WrongOld123',
      rejected: true,
      error: incorrect,
    );
  });
}
