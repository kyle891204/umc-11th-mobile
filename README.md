# MovieLog

UMC 11th Flutter 워크북 실습 프로젝트입니다. 영화 정보를 탐색하고 평점과 즐겨찾기를 기록합니다.

## 실행 준비

1. 프로젝트 루트에 `.env` 파일을 만들고 TMDB API Read Access Token을 넣습니다. (`.env.example` 참고, `.env`는 Git에 올라가지 않습니다.)

   ```
   TMDB_ACCESS_TOKEN=발급받은_READ_ACCESS_TOKEN
   ```

2. 패키지를 설치하고 실행합니다.

   ```bash
   flutter pub get
   flutter run
   ```

## 구조

```
lib/
├─ app/          MultiProvider와 MaterialApp.router
├─ core/         설정(.env)과 Dio Client
├─ data/         DTO와 Service (HTTP 요청·응답 변환)
├─ view_models/  화면별 ChangeNotifier
├─ screens/      화면과 화면 전용 Widget
├─ widgets/      공통 Widget
├─ router/       GoRouter 설정
└─ theme/        색상·글꼴·테마
```
