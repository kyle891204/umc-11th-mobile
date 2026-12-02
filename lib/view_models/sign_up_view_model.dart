import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/services/member_check_service.dart';

enum CheckStatus { idle, checking, available, duplicated, error }

/// 닉네임·이메일이 서로 영향을 주지 않도록 필드마다 상태를 따로 관리합니다.
class DuplicateCheckState {
  DuplicateCheckState({required this.duplicatedMessage});

  final String duplicatedMessage;

  CheckStatus status = CheckStatus.idle;
  String? errorText;

  /// 서버가 마지막으로 "중복"이라고 응답한 값
  String? _duplicatedValue;
  String _currentValue = '';
  int _requestVersion = 0;

  /// 통신 중이거나 중복이 확인된 값이면 다시 누를 수 없습니다.
  bool get canCheck =>
      status != CheckStatus.checking && status != CheckStatus.duplicated;
}

class SignUpViewModel extends ChangeNotifier {
  SignUpViewModel(this._service);

  final MemberCheckService _service;

  final nickname = DuplicateCheckState(duplicatedMessage: '이미 사용 중인 닉네임입니다.');
  final email = DuplicateCheckState(duplicatedMessage: '이미 사용 중인 이메일입니다.');

  bool _disposed = false;

  bool get isChecked =>
      nickname.status == CheckStatus.available &&
      email.status == CheckStatus.available;

  void onNicknameChanged(String value) => _onChanged(nickname, value);

  void onEmailChanged(String value) => _onChanged(email, value);

  Future<void> checkNickname(String value) =>
      _check(nickname, value, _service.checkNickname);

  Future<void> checkEmail(String value) =>
      _check(email, value, _service.checkEmail);

  /// 입력이 바뀌면 이전 결과와 기다리던 응답을 무효화합니다.
  /// 방금 중복이었던 값과 같으면 서버에 다시 묻지 않고 즉시 중복 상태로 되돌립니다.
  void _onChanged(DuplicateCheckState field, String value) {
    final trimmed = value.trim();
    if (trimmed == field._currentValue) return;
    field._currentValue = trimmed;
    field._requestVersion++;
    if (field._duplicatedValue != null && trimmed == field._duplicatedValue) {
      field.status = CheckStatus.duplicated;
      field.errorText = field.duplicatedMessage;
    } else {
      field.status = CheckStatus.idle;
      field.errorText = null;
    }
    _notify();
  }

  Future<void> _check(
    DuplicateCheckState field,
    String value,
    Future<bool> Function(String) request,
  ) async {
    final requested = value.trim();
    field._currentValue = requested;
    if (requested.isEmpty || !field.canCheck) return;

    final version = ++field._requestVersion;
    field.status = CheckStatus.checking;
    field.errorText = null;
    _notify();

    bool isStale() =>
        _disposed ||
        version != field._requestVersion ||
        field._currentValue != requested;

    try {
      final available = await request(requested);
      if (isStale()) return;
      field.status = available ? CheckStatus.available : CheckStatus.duplicated;
      field.errorText = available ? null : field.duplicatedMessage;
      if (!available) field._duplicatedValue = requested;
    } on DioException {
      if (isStale()) return;
      // 통신 실패는 "중복"과 다른 상태와 문구로 구분합니다.
      field.status = CheckStatus.error;
      field.errorText = '중복 확인에 실패했습니다. 다시 시도해 주세요.';
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    nickname._requestVersion++;
    email._requestVersion++;
    super.dispose();
  }
}
