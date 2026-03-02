#!/bin/bash
# fix_ios_pbxproj.sh
# Godot iOS 내보내기 후 project.pbxproj의 파싱 오류를 자동으로 수정합니다.
#
# 문제: Godot이 DEVELOPMENT_TEAM 값을 따옴표 없이 생성함
#   - 비어 있을 때:  DEVELOPMENT_TEAM =  ;      (invalid)
#   - 한글일 때:     DEVELOPMENT_TEAM = 성화 이; (invalid)
# 해결: 따옴표로 감싸거나 빈 문자열 ""로 교체
#
# 사용법:
#   ./tools/fix_ios_pbxproj.sh
#   (Godot에서 iOS Export Project 실행 직후 실행)

PBXPROJ="ios/godot-first-defense.xcodeproj/project.pbxproj"

if [ ! -f "$PBXPROJ" ]; then
  echo "ERROR: $PBXPROJ not found. Run Godot iOS export first."
  exit 1
fi

python3 - <<'EOF'
import re, sys

path = "ios/godot-first-defense.xcodeproj/project.pbxproj"
content = open(path, encoding="utf-8").read()

before = content

# DEVELOPMENT_TEAM / DevelopmentTeam: 따옴표 없는 값 → ""
content = re.sub(r'(DEVELOPMENT_TEAM\s*=\s*)[^";\n][^;\n]*;', r'\1"";', content)
content = re.sub(r'(DEVELOPMENT_TEAM\s*=\s*);',               r'\1"";', content)
content = re.sub(r'(DevelopmentTeam\s*=\s*)[^";\n][^;\n]*;',  r'\1"";', content)
content = re.sub(r'(DevelopmentTeam\s*=\s*);',                 r'\1"";', content)

open(path, "w", encoding="utf-8").write(content)
changed = content != before
print("pbxproj fixed." if changed else "pbxproj already clean — no changes needed.")
EOF

echo "Done. Now open Xcode:"
echo "  open ios/godot-first-defense.xcodeproj"
