#!/bin/bash
# Generates EnglishWords.xcodeproj and opens it in Xcode.
# Usage:  ./setup.sh                 (normal)
#         ./setup.sh --no-app-group  (if Xcode says your team does not support App Groups)
set -euo pipefail
cd "$(dirname "$0")"

USE_APP_GROUP=1
[ "${1:-}" = "--no-app-group" ] && USE_APP_GROUP=0

if ! xcode-select -p >/dev/null 2>&1 || [ ! -d "$(xcode-select -p)/Platforms" ]; then
  echo "❌ Потрібен Xcode. Встанови його з App Store, відкрий один раз, потім запусти скрипт знову."
  exit 1
fi

# 1. XcodeGen: from Homebrew if present, otherwise a local copy in .tools/
if command -v xcodegen >/dev/null 2>&1; then
  XCODEGEN="xcodegen"
elif [ -x ".tools/xcodegen/bin/xcodegen" ]; then
  XCODEGEN=".tools/xcodegen/bin/xcodegen"
else
  echo "⬇️  Завантажую XcodeGen..."
  mkdir -p .tools
  curl -fsSL -o .tools/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/latest/download/xcodegen.zip
  unzip -q -o .tools/xcodegen.zip -d .tools
  rm .tools/xcodegen.zip
  XCODEGEN=".tools/xcodegen/bin/xcodegen"
fi

# 2. Unique bundle id prefix, created once and kept in .bundle_prefix
if [ ! -f .bundle_prefix ]; then
  user=$(whoami | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9')
  echo "com.${user:-me}$((RANDOM % 9000 + 1000))" > .bundle_prefix
fi
PREFIX=$(cat .bundle_prefix)

# 3. Signing team: taken from the "Apple Development" certificate if Xcode already created one
TEAM=$(security find-certificate -c "Apple Development" -p 2>/dev/null \
  | openssl x509 -noout -subject 2>/dev/null \
  | sed -n 's/.*OU *= *\([A-Z0-9]\{10\}\).*/\1/p' | head -n 1 || true)

if [ "$USE_APP_GROUP" = "1" ]; then
  GROUP="group.${PREFIX}.englishwords"
  APP_ENT="App/EnglishWords.entitlements"
  WIDGET_ENT="Widget/EnglishWordsWidget.entitlements"
else
  GROUP=""
  APP_ENT=""
  WIDGET_ENT=""
fi

cat > local.yml <<EOF
settings:
  base:
    BUNDLE_PREFIX: ${PREFIX}
    DEVELOPMENT_TEAM: "${TEAM}"
    APP_GROUP_ID: "${GROUP}"
    APP_ENTITLEMENTS: "${APP_ENT}"
    WIDGET_ENTITLEMENTS: "${WIDGET_ENT}"
EOF

"$XCODEGEN" generate --quiet

echo ""
echo "✅ Проєкт готовий: EnglishWords.xcodeproj"
echo "   Bundle ID: ${PREFIX}.englishwords"
if [ -z "$TEAM" ]; then
  echo "⚠️  Команду підпису не знайдено. В Xcode: Settings → Accounts → + → Apple ID."
  echo "   Потім вибери Team (Personal Team) у Signing & Capabilities для обох таргетів"
  echo "   або просто запусти ./setup.sh ще раз — команда підтягнеться сама."
fi
open EnglishWords.xcodeproj
