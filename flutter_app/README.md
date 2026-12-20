# 한강주차 — Flutter 별도 버전

기존 SwiftUI 앱 및 웹 고도화 브랜치를 수정하지 않는 독립 Flutter 프로젝트입니다.
사용자용 홈·지도·즐겨찾기·주차 현황, 공원·이름 검색, 빈자리 필터, 거리/이름/빈자리 정렬, 상세·요금·길찾기 제공을 목표로 합니다.
거리 정렬은 난지공원 예시 좌표 기준이며 운전거리나 현재 위치 기반이 아닙니다.
즐겨찾기는 사용 기기에 저장됩니다. 예시 데이터와 실제 데이터를 분리합니다.

## 실행
Flutter 3.32.8 이상 권장. 이 폴더에서:
```bash
flutter pub get
flutter test
flutter run -d chrome
```
Android/iOS 플랫폼 파일은 SDK 설치 환경에서 `flutter create --platforms=android,ios .`로 생성 후 실행.
네이티브 실행 시 `--dart-define=PARKING_API_URL=https://YOUR_PREVIEW_DOMAIN/api/parking` 지정.
웹의 기본 API는 동일 오리진 /api/parking.
Vercel에서는 `bash build.sh`가 SDK 설치, 테스트 및 실제 Flutter Web 컴파일을 수행합니다.

## API
Vercel의 서버 전용 환경변수 SEOUL_PARKING_API_KEY. 키는 Dart define, Git 또는 빌드 결과에 포함하지 않습니다.
서울시 시영주차장 실시간 주차대수 API(GetParkingInfo) 응답에서 한강 관련 주차장을 선별하고, 실시간 제공 여부·총면수·현재 차량수를 검증합니다.
HTTPS 호출이 실패하거나 한강 주차장이 반환되지 않으면 예시 상태를 명시합니다. 데이터가 없을 때 빈자리를 0으로 표현하지 않습니다.
출처: https://data.seoul.go.kr/dataList/OA-21709/A/1/datasetView.do
지도: OpenStreetMap contributors. AI 시간대별 예측, 푸시 알림, 계정 동기화, 실제 위치 기반 거리 계산은 기존 API 및 플랫폼 검증 후 연결해야 합니다.
