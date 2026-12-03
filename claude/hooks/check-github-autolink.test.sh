#!/usr/bin/env bash
# check-github-autolink.sh が止めるコマンドと通すコマンドを確かめる
# 使い方: bash claude/hooks/check-github-autolink.test.sh
set -uo pipefail

HOOK="$(cd "$(dirname "$0")" && pwd)/check-github-autolink.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# ~/ や $HOME で始まるパスを試すため、HOME を作業用ディレクトリに向ける
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/sp ace"

printf '%s\n' '本文' '直した（91c96dc）。' > "$WORK/bad.md"
printf '%s\n' '本文' '直した (91c96dc)。' > "$WORK/good.md"
printf '%s\n' '直した（91c96dc）。' > "$WORK/sp ace/bad.md"
printf '%s\n' 'コミット 91c96dcで直した' > "$HOME/bad.md"

pass=0
fail=0
# $1: 期待する結果（deny か allow）、$2: hook に渡すコマンド。相対パスは作業用ディレクトリを基準に解決する
run_case() {
  local expected="$1" cmd="$2" out status actual
  out=$(jq -n --arg c "$cmd" --arg cwd "$WORK" '{tool_input: {command: $c}, cwd: $cwd}' | bash "$HOOK")
  status=$?
  if [ "$status" -ne 0 ]; then
    actual="error($status)"
  elif [ -z "$out" ]; then
    actual=allow
  else
    actual=$(jq -r '.hookSpecificOutput.permissionDecision' <<<"$out")
  fi
  if [ "$actual" = "$expected" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'FAIL: %s を期待したが %s だった\n  %s\n' "$expected" "$actual" "$cmd"
  fi
}

# 全角文字に接していない SHA は通す
run_case allow 'gh pr comment 1 --body "コミット 91c96dc で直した。"'
run_case allow 'gh pr comment 1 --body "直した (91c96dc)。"'
run_case allow 'gh pr comment 1 --body "直した 91c96dc。"'
run_case allow 'gh pr comment 1 --body "直した 91c96dc」"'

# 直前が全角文字の SHA は止める
run_case deny 'gh pr comment 1 --body "直した（91c96dc）。"'
run_case deny 'gh pr comment 1 --body "直した。91c96dc で"'
run_case deny 'gh pr comment 1 --body "🤖91c96dc"'

# 直後にかな・漢字・全角英数字が続く SHA と #番号 は止める
run_case deny 'git commit -m "コミット 91c96dcで直した"'
run_case deny 'git commit -m "コミット 91c96dc１件"'
run_case deny 'git commit -m "コミット 91c96dcＡ"'
run_case deny 'gh issue comment 1 --body "#12で直した"'

# #番号 は直前が全角文字でも通す
run_case allow 'gh issue comment 1 --body "（#12）で直した"'
run_case allow 'gh issue comment 1 --body "直した#12。"'

# 7〜40 桁の 16 進を SHA として扱う
run_case deny 'gh pr comment 1 --body "（0123456789abcdef0123456789abcdef01234567）"'
run_case allow 'gh pr comment 1 --body "値は0123456789abcdef0123456789abcdef012345678"'
run_case allow 'gh pr comment 1 --body "値は0123456789abcdef0123456789abcdef012345678で"'
run_case allow 'gh pr comment 1 --body "件数は123456件"'

# SHA や #番号 でない英数字も止まる（和欧間に半角スペースを入れれば通る）
run_case deny 'gh pr comment 1 --body "件数は1234567件"'
run_case allow 'gh pr comment 1 --body "件数は 1234567 件"'

# コードの中はリンクにならないので調べない。コードが複数あっても、その間の本文は調べる
run_case allow "gh pr comment 1 --body '悪い例: \`直した（91c96dc）。\`'"
run_case deny "gh pr comment 1 --body '悪い例: \`x\` 直した（91c96dc）。'"
run_case deny "gh pr comment 1 --body '\`a\` 直した（91c96dc） \`b\`'"
run_case allow "gh pr comment 1 --body '\`\`\`
ハッシュdeadbeef1が一致しない
\`\`\`
コミット 91c96dc で直した。'"
run_case deny "gh pr comment 1 --body '\`\`\`
ok
\`\`\`
直した（91c96dc）。'"
run_case deny "gh pr comment 1 --body '\`\`\`
a
\`\`\`
直した（91c96dc）。
\`\`\`
b
\`\`\`'"
# インラインコードの直後の SHA は GitHub がリンクにするので通す
run_case allow "gh pr comment 1 --body '直した\`x\`91c96dc を見る'"

# heredoc で書いた本文も調べる
run_case deny "git commit -m \"\$(cat <<'EOF'
docs: 何かを直す

直した（91c96dc）。
EOF
)\""
run_case allow "gh pr comment 1 --body \"\$(cat <<'EOF'
コミット 91c96dc で直した。
EOF
)\""
run_case allow 'gh pr comment 1 --body-file - <<<"コミット 91c96dc で直した。"'

# ファイルで渡した本文も調べる
run_case deny 'gh pr create --draft --title t --body-file bad.md'
run_case allow 'gh pr create --draft --title t --body-file good.md'
run_case deny "gh pr edit 1 --body-file '$WORK/bad.md'"
run_case deny "gh pr comment 1 --body-file \"$WORK/sp ace/bad.md\""
run_case deny 'gh pr comment 1 -F bad.md'
run_case deny 'git commit -F bad.md'
run_case deny 'git commit --file=bad.md'
run_case deny 'git commit -F ~/bad.md'
run_case deny 'gh pr comment 1 --body-file "$HOME/bad.md"'
run_case deny 'gh pr comment 1 --body-file "${HOME}/bad.md"'
run_case deny "gh api repos/o/r/issues/1/comments -F 'body=@bad.md'"
run_case allow "gh api repos/o/r/issues/1/comments -F 'body=@good.md'"
run_case deny "gh api repos/o/r/issues/1/comments -F body=@\"$WORK/sp ace/bad.md\""
run_case deny 'gh api repos/o/r/issues/1/comments --input bad.md'
run_case deny 'gh pr comment 1 --body "$(cat bad.md)"'
run_case allow 'gh pr comment 1 --body "$(cat good.md)"'
run_case deny 'gh pr comment 1 --body-file - < bad.md'

# ここで解決できないパスは調べずに通す
run_case allow 'gh pr edit 1 --body-file "$SESSION_DIR/body.md"'
run_case allow 'gh pr comment 1 --body-file -'
run_case allow 'gh pr comment 1 --body-file missing.md'

# Markdown 描画 API は投稿しないので調べない。ただし本文にその名前を書いただけでは素通りしない
run_case allow "gh api markdown -f mode=gfm -f text='直した（91c96dc）'"
run_case allow "gh api /markdown -f mode=gfm -f text='直した（91c96dc）'"
run_case deny 'gh api repos/o/r/issues/1/comments -f body="この markdown で 5afce9dの修正"'
run_case deny 'gh pr comment 1 --body "gh api markdown で確かめた。5afce9dの修正"'

# GitHub に本文を送らないコマンドは調べない
run_case allow 'ls 直した（91c96dc）'

echo "pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
