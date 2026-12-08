#!/usr/bin/env bash
# v-view 를 내 컴퓨터의 브라우저(Chrome)에서 실행한다 (macOS·Linux).
#   ./run-web.sh        → 로컬 모드 (이 PC 에만 저장되는 계정으로 로그인, API 키 없이 예시 AI 응답)
#   ./run-web.sh real   → 실제 모드 (v_view/.env 의 OpenAI 키 사용, Firebase 계정 로그인)
set -e
cd "$(dirname "$0")/v_view"

if ! command -v flutter > /dev/null 2>&1; then
  echo "[!] Flutter 를 찾을 수 없어요. https://docs.flutter.dev/get-started/install 에서 설치해 주세요."
  exit 1
fi

flutter pub get > /dev/null

if [ "${1:-demo}" = "real" ]; then
  if [ ! -f .env ]; then
    echo "[!] v_view/.env 가 없어요. .env.example 을 복사해 OPENAI_API_KEY 를 넣어 주세요."
    exit 1
  fi
  echo "실제 모드로 실행합니다 (처음에는 1~2분 걸려요, 끝내려면 q)."
  flutter run -d chrome --dart-define-from-file=.env
else
  echo "로컬 모드로 실행합니다 — 로그인 화면에서 회원가입하거나 체험 계정으로 들어가세요 (처음에는 1~2분 걸려요, 끝내려면 q)."
  flutter run -d chrome --dart-define=VVIEW_DEMO=true
fi
