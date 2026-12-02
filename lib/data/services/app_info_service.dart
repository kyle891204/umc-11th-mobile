import 'package:package_info_plus/package_info_plus.dart';

/// pubspec.yaml의 version(1.0.0+1)을 앱 실행 중에 읽어 "1.0.0 (1)"로 만듭니다.
class AppInfoService {
  Future<String> getVersionLabel() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  }
}
