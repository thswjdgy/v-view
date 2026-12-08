@echo off
rem v-view 를 내 PC 의 브라우저(Chrome)에서 실행한다. 더블클릭하면 된다.
rem 필요한 것: Flutter SDK (https://docs.flutter.dev/get-started/install), Chrome
chcp 65001 > nul
setlocal
cd /d "%~dp0v_view"

where flutter > nul 2> nul
if errorlevel 1 (
  echo.
  echo [!] Flutter 를 찾을 수 없어요.
  echo     https://docs.flutter.dev/get-started/install 에서 설치한 뒤 다시 실행해 주세요.
  echo.
  pause
  exit /b 1
)

echo.
echo  v-view 로컬 실행
echo  ----------------------------------------------
echo   [1] 로컬 모드  - 이 PC 에만 저장되는 계정으로 회원가입·로그인, API 키 없이 예시 AI 응답 (기본)
echo   [2] 실제 모드  - .env 의 OpenAI 키 사용, Firebase 계정으로 로그인
echo  ----------------------------------------------
set "MODE=1"
set /p "MODE=번호를 고르고 Enter (그냥 Enter = 1): "

echo.
echo 패키지를 준비하는 중...
call flutter pub get > nul
if errorlevel 1 (
  echo [!] flutter pub get 에 실패했어요. 인터넷 연결을 확인해 주세요.
  pause
  exit /b 1
)

if "%MODE%"=="2" goto real

echo 로컬 모드로 실행합니다. 로그인 화면에서 회원가입하거나 [체험 계정으로 둘러보기]를 누르세요.
echo 처음에는 브라우저가 뜨기까지 1~2분 걸려요.
echo 끝내려면 이 창에서 q 를 누르세요.
call flutter run -d chrome --dart-define=VVIEW_DEMO=true
goto end

:real
if not exist ".env" (
  echo.
  echo [!] v_view\.env 파일이 없어요.
  echo     v_view\.env.example 을 복사해 .env 로 이름을 바꾸고 OPENAI_API_KEY 를 넣어 주세요.
  echo     키가 없으면 [1] 데모 모드로 실행해 보세요.
  echo.
  pause
  exit /b 1
)
echo 실제 모드로 실행합니다. 처음에는 브라우저가 뜨기까지 1~2분 걸려요.
echo 끝내려면 이 창에서 q 를 누르세요.
call flutter run -d chrome --dart-define-from-file=.env

:end
endlocal
