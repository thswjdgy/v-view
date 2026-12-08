# v-view — AI 기반 가상 면접 코칭 앱

> 카메라로 시선을 분석하고, OpenAI가 맞춤 질문과 피드백을 제공하는 모바일 면접 코칭 앱

[![Flutter CI](https://github.com/thswjdgy/v-view/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/thswjdgy/v-view/actions/workflows/flutter-ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.41-blue)](https://flutter.dev)
[![Riverpod](https://img.shields.io/badge/Riverpod-2.6-purple)](https://riverpod.dev)
[![OpenAI](https://img.shields.io/badge/OpenAI-gpt--4o--mini-green)](https://openai.com)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%2BFirestore-orange)](https://firebase.google.com)
[![Tests](https://img.shields.io/badge/tests-153%20passed-brightgreen)](#testing)

---

## 내 PC에서 바로 실행하기 (가장 쉬운 방법)

[Flutter SDK](https://docs.flutter.dev/get-started/install)와 Chrome 만 있으면 됩니다.

| 운영체제 | 실행 |
|---|---|
| Windows | 저장소 폴더의 **`run-web.bat`** 를 더블클릭 → `1`(로컬) 또는 `2`(실제) 선택 |
| macOS·Linux | `./run-web.sh` (로컬) 또는 `./run-web.sh real` (실제) |

- **로컬 모드**: 서버·API 키 없이 실행합니다. 로그인·회원가입 화면부터 시작하고, 계정과 연습 기록은 이 PC 브라우저에만 저장됩니다(계정마다 기록이 따로 쌓임). AI 대신 예시 응답으로 질문 생성 → 면접 → 리포트 → 기록을 진행합니다. 로그인 화면의 **체험 계정으로 둘러보기**를 누르면 예시 기록 4개가 든 계정(`demo@v-view.app` / `vview1234`)으로 바로 들어갑니다.
- **실제 모드**: `v_view/.env` 에 `OPENAI_API_KEY` 를 넣고 실행하면 실제 AI 질문·피드백을 받습니다 (Firebase 이메일 계정으로 로그인).
- 처음 실행할 때는 컴파일 때문에 브라우저가 뜨기까지 1~2분 걸립니다. 끝내려면 실행 창에서 `q`.
- 시선 분석: 브라우저에서도 카메라를 허용하면 동작합니다 (웹은 MediaPipe 사용, 처음 면접 때 얼굴 감지 모델 약 4MB 를 내려받으므로 인터넷 필요). 불러오지 못하면 "측정 불가"로 표시되고 리포트 총점에서 시선 점수를 뺍니다.

## 웹에서 바로 써보기

설치 없이 브라우저로 열 수 있습니다 → **https://thswjdgy.github.io/v-view/app/**

- 로컬 모드입니다: 회원가입하거나 **체험 계정으로 둘러보기**로 들어가 예시 AI 응답으로 질문 생성 → 면접 → 리포트 → 기록까지 체험합니다. 계정과 기록은 방문자 브라우저에만 저장됩니다.
- 휴대폰 크기로 보면 가장 자연스럽습니다 (PC 는 브라우저 창을 좁히거나 개발자 도구의 모바일 보기).
- 시선 분석은 카메라를 허용하면 브라우저에서도 동작합니다 (MediaPipe Face Landmarker, 사진은 브라우저 안에서만 분석).
- 웹앱은 기존 Pages 사이트(`docs/`) 아래 `docs/app/` 에 들어 있고, `main` 에 앱 코드가 바뀌면 자동으로 다시 빌드됩니다 (`.github/workflows/web-demo.yml`).

## 빠른 시작 — 3분 안에 실행해 보기

API 키나 계정 없이도 바로 돌려볼 수 있습니다. [Flutter SDK](https://docs.flutter.dev/get-started/install)만 있으면 됩니다.

```bash
git clone https://github.com/thswjdgy/v-view.git
cd v-view/v_view
flutter pub get

# ① 로컬 모드 — 이 PC 에만 저장되는 계정으로 로그인, API 키 없이 예시 AI 응답으로 전체 흐름 체험
flutter run -d chrome --dart-define=VVIEW_DEMO=true

# ② 실제 AI 사용 — .env 에 OpenAI 키를 넣고 실행 (아래 3번 참고)
flutter run --dart-define-from-file=.env
```

| 실행 방법 | 로그인 | AI 질문·피드백 | 시선 분석 |
|---|---|---|---|
| 로컬 모드 (`VVIEW_DEMO=true`) | 이 PC 계정 (브라우저에 저장) | 예시 응답 (비용 없음) | 모바일·웹 |
| 키 없이 `flutter run` | 필요 | 기본 질문 은행 + 시선 지표 리포트로 대체 | 모바일·웹 |
| `.env` 키와 함께 실행 | 필요 | OpenAI gpt-4o-mini | 모바일·웹 |

> VS Code 를 쓰면 **실행 및 디버그** 메뉴에서 위 세 가지 실행 설정을 바로 고를 수 있습니다 (`.vscode/launch.json`).
> 시선 분석은 Android·iOS 에서는 ML Kit, 웹에서는 MediaPipe 로 동작합니다. 웹에서 감지 모델을 불러오지 못하면 "측정 불가"로 표시됩니다.

---

## 목차

- [프로젝트 개요](#프로젝트-개요)
- [주요 기능](#주요-기능)
- [기술 스택](#기술-스택)
- [Setup Guide (개발 환경 설정 가이드)](#setup-guide-개발-환경-설정-가이드)
- [Build & Deployment (빌드 및 배포)](#build--deployment-빌드-및-배포)
- [Testing (단위 및 통합 테스트)](#testing-단위-및-통합-테스트)
- [Architecture & Directory Structure (앱 구조)](#architecture--directory-structure-앱-구조)
- [Architecture Decision Records (ADR)](#architecture-decision-records-adr)
- [문서](#문서)

---

## 프로젝트 개요

면접 준비생이 혼자서도 실전과 같은 환경에서 연습할 수 있도록:
- **AI 맞춤 질문** — 직종·회사·자기소개서 기반으로 OpenAI gpt-4o-mini가 생성
- **실시간 시선 분석** — 모바일은 ML Kit, 웹은 MediaPipe 로 카메라 응시 여부를 측정 (기기·브라우저 안에서만 처리)
- **세션 피드백 리포트** — 시선 지표 + Q&A 요약 + 개선 포인트 TOP3
- **로컬 히스토리** — Hive로 기기에 안전하게 저장, 원본 영상 저장 없음

---

## 주요 기능

| # | 기능 | MVP 범위 |
|---|---|---|
| 1 | AI 맞춤 질문 생성 | 질문 수 3/5/7개 + 꼬리 질문 자동 생성 (OpenAI gpt-4o-mini), 면접관 스타일 4종, 실패 시 기본 질문 은행 |
| 2 | 실시간 시선 분석 | 응시율, 분산 횟수/시간 (모바일 ML Kit · 웹 MediaPipe), 얼굴 위치 가이드, 3초 이탈 시 안내·진동 |
| 3 | 세션 피드백 리포트 | 시선 지표 + 개선 포인트 TOP3 + 질문별 AI 평가(점수·잘한 점·아쉬운 점·STAR 모범 답변) + 지난 연습 대비 비교·최근 5회 추이 |
| 4 | 면접 기록 관리 | 로컬 저장, 목록/상세 조회, 삭제, 자주 나온 개선 포인트 태그 |
| 5 | 세션 설정 | 자기소개서 입력/파일(PDF·Word·TXT), 면접 유형별 안내, 직무·전공 자동완성, 질문 수·타이머 선택 |
| 6 | 타이머 / 연속 질문 | 질문별 카운트다운, 시간 초과 시 자동 넘김, 질문 읽어주기(TTS)·음성 답변(STT) |
| 7 | 권한·오류 처리 | 시작 전 카메라 권한 확인, 네트워크 자동 재시도 1회, AI 실패 시 최소 리포트, 강제 종료 후 면접 복구 |
| 8 | 로그인 / 회원가입 / 내 정보 | Firebase Auth 이메일 인증·비밀번호 찾기 (로컬 모드는 이 PC 계정), 계정별 기록 분리, 마이 탭에서 아이디·가입일 확인, 이름 변경, 회원 탈퇴 |

> v2 범위(미구현): STT 발화 분석, 표정/감정 분석

---

## 기술 스택

| 분류 | 기술 | 버전 | 선택 이유 (→ 상세 ADR) |
|---|---|---|---|
| Framework | Flutter | 3.41 | Android/iOS 단일 코드베이스 ([ADR-001](#adr-001-크로스플랫폼-프레임워크로-flutter-선택)) |
| Language | Dart | 3.x | AOT 컴파일, 실시간 시선 처리 적합 |
| State | Riverpod | 2.6.1 | 컴파일 타임 안전성, 테스트 용이 ([ADR-002](#adr-002-상태-관리-라이브러리로-riverpod-선택)) |
| Vision | ML Kit Face Detection | 0.11 | 온디바이스 처리, 개인정보 보호 |
| AI | OpenAI API (gpt-4o-mini) | — | 한국어 면접 질문·피드백 생성 ([ADR-004](#adr-004-ai-백엔드로-openai-gpt-4o-mini-선택)) |
| Local DB | Hive | 1.1.0 | Flutter 친화적 키-값 저장 ([ADR-003](#adr-003-로컬-저장소로-hive-선택)) |
| Auth | Firebase Auth + Firestore | 5.x | 이메일 인증, 사용자 데이터 |
| Network | Dio | 5.8 | 인터셉터, 타임아웃 설정 용이 |
| Config | `--dart-define-from-file` | — | API 키를 코드·저장소 밖 `.env` 에서 실행 시 주입 (`lib/config/app_config.dart`) |
| Chart | fl_chart | 0.70.2 | 시선 추이 시각화 |

---

## Setup Guide (개발 환경 설정 가이드)

> 이 섹션만 따라하면 **약 5분 안에** 앱을 실행할 수 있습니다.
> 더 자세한 트러블슈팅 FAQ는 [docs/SETUP.md](docs/SETUP.md) 참조.

### 1. 필요한 도구 및 버전 (개발 환경)

| 도구 | 버전 | 확인 명령 |
|---|---|---|
| OS | Windows 11 / macOS 13+ / Linux | — |
| Flutter SDK | 3.41 (stable) | `flutter --version` |
| Dart | 3.10+ | `dart --version` |
| JDK | 17 또는 21 (Gradle 8.13 은 JDK 25 미지원) | `java -version` |
| Android SDK | compileSdk 36 / minSdk 24 (Android 7.0+) | Android Studio → SDK Manager |
| Android NDK | 28.2.13676358 | (Gradle 자동 설치) |
| Git | 2.x | `git --version` |
| Xcode (macOS만) | 15+ | `xcode-select --version` |

전체 도구 설치 상태를 한 번에 확인:
```bash
flutter doctor
```
모든 항목이 `[✓]`여야 합니다.

### 2. 저장소 클론 및 의존성 설치

```bash
git clone https://github.com/thswjdgy/v-view.git
cd v-view/v_view
flutter pub get          # → "Got dependencies!" 출력 시 성공
```

### 3. 환경 변수(.env) 설정 — API 키

> **보안 원칙**: API 키는 코드에 하드코딩하지 않고 `.env` 파일을 실행 옵션으로 넘겨 주입합니다.
> `.env`는 `.gitignore`에 포함되어 **절대 커밋되지 않습니다.** 키가 없어도 앱은 빌드·실행됩니다.

```bash
# macOS / Linux
cp .env.example .env

# Windows (PowerShell)
Copy-Item .env.example .env
```

`.env` 파일을 열어 OpenAI API 키를 입력합니다:
```dotenv
OPENAI_API_KEY=sk-proj-...
```

> API 키 발급: [platform.openai.com](https://platform.openai.com/api-keys) → **Create new secret key**
> 키는 `flutter run --dart-define-from-file=.env` 로 넘깁니다. 이 옵션을 빼면 키 없이 실행됩니다.
>
> ⚠️ 앱에 넣은 키는 빌드 결과물(APK·웹)에 포함되어 추출될 수 있습니다. 개인 테스트용 키만 쓰고,
> 공개 배포 시에는 서버(프록시)를 거쳐 호출하도록 바꿔야 합니다.

### 4. 앱 실행

```bash
flutter devices                                   # 연결된 디바이스 확인
flutter run --dart-define-from-file=.env          # 디버그 모드 (핫 리로드 지원)
flutter run -d <id> --dart-define-from-file=.env  # 디바이스 여러 개일 때 지정
```

| 플랫폼 | 실행 방법 |
|---|---|
| Android 에뮬레이터 | AVD 실행 후 `flutter run -d emulator-5554` |
| Android 실기기 | USB 디버깅 활성화 후 `flutter run` |
| iOS 시뮬레이터 (macOS) | `open -a Simulator` 후 `flutter run` |

> **카메라 기능**: 에뮬레이터는 카메라가 제한되므로, 시선 분석 검증은 실기기를 권장합니다.

---

## Build & Deployment (빌드 및 배포)

> 빌드 산출물부터 배포 타겟까지의 전체 파이프라인입니다.
> 서명·배포 상세는 [docs/DEPLOY.md](docs/DEPLOY.md) 참조.

### 빌드 & 배포 파이프라인 (개념도)

```
[1] 코드 푸시 (git push)
        ↓
[2] CI: 정적 분석 + 테스트 게이트
        flutter analyze  →  flutter test (153개)
        ↓ (통과 시에만 진행)
[3] 빌드 (Build Target 선택)
        ├─ Android APK   → flutter build apk --release
        ├─ Android AAB   → flutter build appbundle --release  (Google Play 권장)
        └─ iOS IPA       → flutter build ios --release        (macOS 필요)
        ↓
[4] 서명 (Signing)
        key.properties + v-view-release.jks 자동 적용
        ↓
[5] 배포 (Deployment Target)
        └─ Firebase App Distribution  → 테스터 그룹 배포
           (또는 Google Play / App Store 스토어 출시)
```

### 릴리즈 APK 내려받기 (빌드 환경 없이)

`main`·`week*` 브랜치에 푸시하면 GitHub Actions 가 리눅스 서버에서 릴리즈 APK 를 만듭니다
(`.github/workflows/release-apk.yml`). **Actions → Release APK → 최근 실행 → Artifacts** 에서 내려받으면 됩니다.
`v1.2.0` 처럼 `v` 로 시작하는 태그를 올리면 GitHub Release 에도 첨부됩니다.

- API 키는 넣지 않은 빌드입니다 (AI 맞춤 질문 대신 기본 질문 은행으로 연습).
- 서명 Secrets(`ANDROID_KEYSTORE_BASE64` 등, 워크플로 파일 주석 참고)가 없으면 디버그 키로 서명됩니다.

### 빌드 명령어

```bash
# 디버그 빌드 (빠른 확인)
flutter build apk --debug --dart-define-from-file=.env
# → build/app/outputs/flutter-apk/app-debug.apk

# 릴리즈 빌드 (android/key.properties 가 없으면 디버그 키로 서명)
flutter build apk --release --dart-define-from-file=.env
# → build/app/outputs/flutter-apk/app-release.apk (약 80MB)

# App Bundle (Google Play 권장 포맷)
flutter build appbundle --release --dart-define-from-file=.env
# → build/app/outputs/bundle/release/app-release.aab
```

### CI/CD 개념 (GitHub Actions 예시)

PR·푸시마다 분석과 테스트를 자동으로 돌리는 워크플로가 저장소에 있습니다 (`.github/workflows/flutter-ci.yml`).
아래는 배포까지 확장할 때의 예시입니다. `.env`는 커밋하지 않으므로 **CI Secrets에서 주입**합니다.

```yaml
# .github/workflows/build.yml (개념 예시)
name: Build & Deploy
on:
  push:
    branches: [main]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: '3.41.4' }
      - run: cd v_view && flutter pub get
      - run: cd v_view && flutter analyze          # 정적 분석 게이트
      - run: cd v_view && flutter test             # 테스트 게이트
      - run: echo "OPENAI_API_KEY=${{ secrets.OPENAI_API_KEY }}" > v_view/.env
      - run: cd v_view && flutter build apk --release --dart-define-from-file=.env
      # → 산출 APK를 Firebase App Distribution으로 배포
```

### 배포 전 체크리스트

- [x] `flutter analyze` — 이슈 없음
- [x] `flutter test` — 153개 전체 통과
- [x] `.env` 실제 키 설정 (미커밋 확인)
- [x] `pubspec.yaml` 버전 (`1.1.0+2`)
- [x] AndroidManifest 권한 (CAMERA, INTERNET, RECORD_AUDIO)
- [x] 릴리즈 서명 (`v-view-release.jks` + `key.properties`)
- [ ] Firebase App Distribution 배포

---

## Testing (단위 및 통합 테스트)

> 전체 테스트 전략 상세는 [docs/TESTING.md](docs/TESTING.md) 참조.

### 테스트 레벨

| 레벨 | 도구 | 대상 | 목적 |
|---|---|---|---|
| **Unit Test (단위)** | `flutter_test` | `domain/`, `state/`, `data/` | 핵심 비즈니스 로직 검증 |
| **Widget Test** | `flutter_test` | `ui/` 위젯 | UI 렌더링 검증 |
| **Integration Test (통합)** | `integration_test` | 전체 흐름 | E2E 시나리오 검증 |

### 실행 방법

```bash
flutter test                  # 전체 단위/위젯 테스트
flutter test test/data/remote/gaze/gaze_analyzer_test.dart   # 특정 파일
flutter test --coverage       # 커버리지 측정 (coverage/lcov.info)
flutter test integration_test # 통합 테스트 (실기기/에뮬레이터)
```

### 실제 실행 결과 (예시)

```
$ flutter test
00:00 +1: GazeAnalyzer.computeMetrics 응시율 계산 전체 프레임 응시 시 응시율 100%
00:00 +5: GazeAnalyzer 분산 상태가 1초 미만이면 카운트되지 않는다
00:01 +28: InterviewNotifier nextQuestion(답변있음) — 꼬리 질문 삽입 후 isFollowUp=true
00:01 +37: SessionInputNotifier.isValid 필수 입력 3개 모두 있을 때 isValid = true
00:08 +153: All tests passed!    ← ✅ 153개 전체 통과
```

### 핵심 테스트 케이스 (Unit Test)

**① 시선 분산 횟수 — 가장 중요한 비즈니스 규칙**
```dart
// test/data/remote/gaze/gaze_analyzer_test.dart
test('분산 상태가 1초 미만이면 카운트되지 않는다', () {
  final frames = [
    GazeFrame(isGazing: false, faceDetected: true, timestamp: t0),
    GazeFrame(isGazing: true,  faceDetected: true, timestamp: t0 + 900ms), // 0.9초
  ];
  expect(analyzer.computeMetrics(frames).distractionCount, 0); // 1초 미만 → 카운트 안됨
});

test('응시율 공식: 응시 프레임 / 전체 프레임 × 100', () {
  // 10프레임 중 8프레임 응시 → 80%
  expect(metrics.gazeRate, closeTo(80.0, 0.1));
});
```

**② 세션 입력 유효성 (State 테스트 — `ProviderContainer` 활용)**
```dart
// test/state/session_setup/session_input_notifier_test.dart
test('필수 입력 3개 모두 있을 때 isValid = true', () {
  notifier.setPosition('백엔드 개발자');
  notifier.setCompany('카카오');
  notifier.setSelfIntroduction('저는 3년차...');
  expect(notifier.isValid, true);
});
```

**③ AI 실패 시 최소 리포트 대체 (Fallback)**
```dart
// test/state/report/report_notifier_test.dart
test('gazeRate < 70이면 화면 응시 유지 개선 포인트가 포함된다', () {
  // OpenAI API 실패 시에도 시선 지표 기반 fallback 리포트 생성 보장
});
```

### 테스트 작성 원칙

1. **비즈니스 규칙 우선** — 시선 분산 1초 기준, 응시율 공식은 반드시 테스트
2. **외부 의존성 모킹** — OpenAI API·ML Kit은 Fake/Mock 객체 사용
3. **엣지 케이스 포함** — 빈 프레임, 얼굴 미검출, API 실패
4. **Riverpod `ProviderContainer`** — State 테스트는 실제 Provider로 검증

---

## Architecture & Directory Structure (앱 구조)

> 시스템 설계 상세는 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) 참조.

### 레이어 아키텍처 (단방향 의존성)

4계층 클린 아키텍처로, 의존성은 **항상 한 방향으로만** 흐릅니다.

```
┌─────────────────────────────────────────────┐
│   UI Layer (lib/ui/)                         │  화면·위젯
│   session_setup │ interview │ questions      │
│   report │ history │ auth │ home             │
└───────────────────┬─────────────────────────┘
                    │ watch / read (Riverpod)
┌───────────────────▼─────────────────────────┐
│   State Layer (lib/state/)                   │  Riverpod Providers
│   sessionInput │ interview │ gaze            │
│   report │ history │ auth                    │
└───────────────────┬─────────────────────────┘
                    │ call
┌───────────────────▼─────────────────────────┐
│   Domain Layer (lib/domain/)                 │  순수 Dart 엔티티
│   SessionInput │ InterviewQuestion │ Gaze…   │  (어떤 레이어도 import 안 함)
└──────────┬─────────────────────┬─────────────┘
           │                     │
┌──────────▼──────────┐  ┌───────▼──────────────┐
│  data/local/        │  │  data/remote/         │
│  Hive (4 Box)       │  │  OpenAI API           │
│  sessions/reports/  │  │  ML Kit Gaze          │
│  history/input      │  │  Firebase Auth        │
└─────────────────────┘  └───────────────────────┘
```

**의존성 규칙 (Dependency Rule)**
- `ui/` → `state/`만 참조 (data 직접 접근 금지)
- `state/` → `domain/` + `data/` 참조
- `domain/` → 아무것도 import하지 않음 (테스트·재사용성 극대화)
- `data/` → `domain/`만 참조

### 디렉토리 구조

```
v-view/
├── v_view/                       # Flutter 앱 (주 작업 공간)
│   ├── lib/
│   │   ├── main.dart             # 진입점 (ProviderScope, Hive 초기화)
│   │   ├── app.dart              # MaterialApp, 테마, 라우팅
│   │   ├── ui/                   # ── 화면·위젯 (레이어 1)
│   │   │   ├── session_setup/    #   세션 설정
│   │   │   ├── questions/        #   AI 질문 리스트
│   │   │   ├── interview/        #   면접 진행 + 카메라
│   │   │   ├── report/           #   피드백 리포트
│   │   │   ├── history/          #   기록 목록/상세
│   │   │   ├── auth/             #   로그인/회원가입
│   │   │   └── home/             #   홈
│   │   ├── state/                # ── Riverpod Providers (레이어 2)
│   │   ├── domain/               # ── 엔티티 (레이어 3, 순수 Dart)
│   │   ├── data/
│   │   │   ├── local/            #   Hive datasources (레이어 4a)
│   │   │   └── remote/           #   OpenAI·ML Kit·Firebase (레이어 4b)
│   │   └── theme/                # AppTheme, AppColors
│   ├── test/                     # 단위·위젯·E2E 테스트 (153개)
│   ├── android/ · ios/           # 플랫폼 네이티브 설정
│   └── pubspec.yaml
├── docs/                         # 설계·운영 문서
│   ├── ARCHITECTURE.md · SETUP.md · DEPLOY.md · TESTING.md
│   └── ADR/                      # 아키텍처 결정 기록 5건
├── AGENTS.md                     # AI Agent 운용 지침
├── CLAUDE.md                     # AI 코딩 원칙
└── README.md
```

**기능별 파일 맵 (수직 슬라이스)**

| 기능 | UI | State | Domain | Data |
|---|---|---|---|---|
| 세션 설정 | ui/session_setup/ | state/session_setup/ | domain/session_setup/ | data/local/session/ |
| 면접 진행 | ui/interview/ | state/interview/ | domain/interview/ | data/remote/ai/ |
| 시선 분석 | ui/interview/ | state/gaze/ | domain/gaze/ | data/remote/gaze/ |
| 리포트 | ui/report/ | state/report/ | domain/report/ | data/local/report/ |
| 히스토리 | ui/history/ | state/history/ | domain/history/ | data/local/history/ |

---

## Architecture Decision Records (ADR)

> 핵심 기술 결정을 표준 포맷(**Context · Decision · Status · Consequence**)으로 기록합니다.
> 원본 전문: [docs/ADR/](docs/ADR/)

### ADR-001: 크로스플랫폼 프레임워크로 Flutter 선택

| 항목 | 내용 |
|---|---|
| **Status (상태)** | ✅ Accepted (2026-05-10) |
| **Context (배경)** | Android/iOS 모두 타겟. 개발 리소스 1인이라 단일 코드베이스가 필수. 후보: Flutter / React Native / 네이티브 분리 개발. |
| **Decision (결정)** | **Flutter (Dart)** 채택. |
| **Consequence (결과)** | (+) `google_mlkit_face_detection`·`camera` 플러그인이 안정적, Dart AOT로 실시간 시선 처리 성능 확보, 자체 렌더링으로 양 플랫폼 UI 일관성. (−) iOS 빌드는 macOS 환경 필요, 네이티브 권한 설정(AndroidManifest/Info.plist) 별도 관리. |

**기각 대안**: React Native(ML Kit 플러그인 불안정, JS Bridge 오버헤드) / 네이티브 분리(1인 유지비용 과다)

### ADR-002: 상태 관리 라이브러리로 Riverpod 선택

| 항목 | 내용 |
|---|---|
| **Status (상태)** | ✅ Accepted (2026-05-10) |
| **Context (배경)** | 면접 세션 중 여러 화면이 동일 상태(질문 목록·시선 지표·타이머)를 공유. 후보: Riverpod / Provider / BLoC / GetX. |
| **Decision (결정)** | **Riverpod 2.x (`StateNotifierProvider`)** 채택. |
| **Consequence (결과)** | (+) 컴파일 타임 안전성으로 런타임 에러 차단, `ProviderContainer`로 독립 단위 테스트 가능, mock 오버라이드 용이, 코드 생성 불필요로 `hive_generator`와 버전 충돌 회피. 5개 Notifier(session·interview·gaze·report·history) 구현. (−) Provider 대비 러닝커브 존재. |

**기각 대안**: Provider(컴파일 안전성 부족) / BLoC(보일러플레이트 과다) / GetX(전역 상태로 테스트 곤란)

### ADR-003: 로컬 저장소로 Hive 선택

| 항목 | 내용 |
|---|---|
| **Status (상태)** | ✅ Accepted (2026-05-10) |
| **Context (배경)** | 세션 기록·리포트·사용자 입력을 기기 로컬에 영구 저장. **원본 카메라 영상은 저장 금지**라는 개인정보 보호 원칙 존재. 후보: Hive / SQLite / shared_preferences / Isar. |
| **Decision (결정)** | **Hive (`hive_flutter` 1.1.0)** 채택. |
| **Consequence (결과)** | (+) Flutter 친화적 설정, 구조화된 Map 직접 저장, 경량, 수동 직렬화로 `hive_generator` 의존성 제거(source_gen 충돌 회피). 4개 Box(`sessions`·`reports`·`history`·`session_input`) 운영, 원본 영상은 어떤 Box에도 미저장. (−) 복잡한 관계형 쿼리 부적합(현 요구엔 불필요). |

**기각 대안**: sqflite(스키마·마이그레이션 부담) / shared_preferences(중첩 구조 저장 불편) / Isar(source_gen 충돌 우려)

### ADR-004: AI 백엔드로 OpenAI gpt-4o-mini 선택

| 항목 | 내용 |
|---|---|
| **Status (상태)** | ✅ Accepted (2026-05-10) |
| **Context (배경)** | 면접 질문·꼬리 질문·피드백 생성에 LLM 필요. 한국어 면접 특화 품질과 비용·접근성이 기준. 후보: OpenAI / Claude / Gemini / 온디바이스 LLM. |
| **Decision (결정)** | **OpenAI API (`gpt-4o-mini`)** 채택. |
| **Consequence (결과)** | (+) 한국어 면접 질문·피드백 품질 우수, 자기소개서 전문+히스토리를 한 번에 전달, JSON 형식 준수율 높음, 저비용·발급 용이. API 키는 `.env`(`OPENAI_API_KEY`)로만 로드, 30초 타임아웃, 실패 시 시선 지표 기반 최소 리포트로 자동 대체, 원본 영상·오디오는 요청에 미포함. (−) 네트워크 의존(오프라인 불가) → fallback으로 완화. |

**기각 대안**: Gemini(한국어 면접 품질 검증 미흡) / 온디바이스 LLM(모바일 성능 한계, 한국어 품질 불안정)

### ADR-005: 시선 분석 라이브러리로 ML Kit 선택

| 항목 | 내용 |
|---|---|
| **Status (상태)** | ✅ Accepted (2026-05-10) |
| **Context (배경)** | 카메라 프레임에서 얼굴·눈 위치를 실시간 감지해 응시 여부 측정. 온디바이스 처리(개인정보)와 7주 내 Flutter 연동 가능성이 기준. 후보: ML Kit / MediaPipe / 자체 TFLite 모델. |
| **Decision (결정)** | **ML Kit Face Detection (`google_mlkit_face_detection`)** 채택. |
| **Consequence (결과)** | (+) 모델이 앱 내부에 내장 → 원본 영상 서버 미전송으로 개인정보 보호, 오프라인 동작, Flutter 공식 패키지로 양 플랫폼 안정. YUV_420_888 → NV21 변환(row/pixel stride 반영) 후 `InputImage` 생성. 비전 로직이 Data 레이어에 격리돼 교체 용이. (−) MediaPipe 대비 정확도 편차 → 미검출 시 '측정 불가/참고용' 표시로 완화. |

**기각 대안**: MediaPipe(Android/iOS 네이티브 설정 각각 필요 → 7주 일정 리스크) / 자체 TFLite 모델(학습·튜닝 비용 과다)

> **결정 트레이드오프 요약**: 모든 선택의 공통 기준은 **① 1인 개발 생산성 ② 테스트 용이성 ③ 개인정보 보호(원본 영상 미저장)**. 다섯 결정 모두 "코드 생성 의존성 제거"로 빌드 충돌을 피하고 단위 테스트 가능성을 극대화하는 방향으로 수렴합니다.

---

## 문서

### 기획 및 요구사항
| 문서 | 설명 |
|---|---|
| [기능명세서 (요구사항)](md/AI%20기반%20가상%20면접%20코칭%20앱%20v-view_기능명세서_2026-05-10.md) | 기획서 · MVP 기능 요구사항 정의 |
| [WBS / 일정](md/WBS.md) | 8주 작업 분류 체계(WBS) 및 마일스톤 일정 |
| [.planning/](\.planning/) | 비전·요구사항·리스크 기획 문서 모음 |

### 설계 및 아키텍처
| 문서 | 설명 |
|---|---|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | 시스템 아키텍처 설계 |
| [docs/ADR/](docs/ADR/) | 아키텍처 결정 기록(ADR) 5건 |

### 개발 환경 · 빌드 · 배포 · 테스트
| 문서 | 설명 |
|---|---|
| [docs/SETUP.md](docs/SETUP.md) | 개발 환경 설정 + 트러블슈팅 FAQ |
| [docs/DEPLOY.md](docs/DEPLOY.md) | 빌드·서명·배포 가이드 |
| [docs/TESTING.md](docs/TESTING.md) | 단위 테스트·통합 테스트 전략 |

### AI Agent 운용
| 문서 | 설명 |
|---|---|
| [AGENTS.md](AGENTS.md) | AI Agent 워크플로우·Rules·Skills·Commands 통합 지침 |
| [AUTHORING.손정효.md](AUTHORING.손정효.md) | 나만의 AI Agent 부트스트래핑 방법론 |
| [WIKI.md](WIKI.md) | LLM & Vibe Coding Wiki — 암묵지·트러블슈팅·성능 최적화 |
| [CLAUDE.md](CLAUDE.md) | AI 코딩 원칙 (Agent 시스템 프롬프트) |

---

> **저장소**: [github.com/thswjdgy/v-view](https://github.com/thswjdgy/v-view)
