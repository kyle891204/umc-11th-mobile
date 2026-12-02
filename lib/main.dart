import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app/movie_log_app.dart';
import 'core/storage/token_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // .env 로드가 끝나기 전에 값을 읽으면 빈 값이 되므로 runApp 전에 기다립니다.
  await dotenv.load(fileName: '.env');
  // 로그인 상태를 읽기 전에, 재설치로 남은 이전 Keychain 값을 정리합니다.
  try {
    await clearStaleSecureStorageOnFirstInstall();
  } catch (_) {
    // 정리 실패가 앱 실행을 막지 않도록 합니다. 세션 복원 단계에서 다시 검증합니다.
  }
  runApp(const MovieLogApp());
}
