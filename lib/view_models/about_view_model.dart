import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../data/services/app_info_service.dart';

class AboutViewModel extends ChangeNotifier with SafeNotify {
  AboutViewModel(this._service);

  final AppInfoService _service;

  String versionLabel = '확인 중...';

  /// 읽기에 실패해도 화면 전체를 오류로 만들지 않고 문구만 바꿉니다.
  Future<void> load() async {
    try {
      versionLabel = await _service.getVersionLabel();
    } catch (_) {
      versionLabel = '확인할 수 없음';
    }
    notifyIfAlive();
  }
}
