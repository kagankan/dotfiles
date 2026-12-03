#!/usr/bin/env bash
# GitHub に送る文章で、自動リンクにならない位置にある commit SHA と #番号 を検出して deny する。
# GitHub は、直前が全角文字の SHA と、直後にかな・漢字・全角英数字が続く SHA・#番号 をリンクにしない
# （直後の全角の句読点や閉じ括弧はリンクの妨げにならない）。
# 判定を変えたら、dotfiles リポジトリの claude/hooks/check-github-autolink.test.sh で確かめる。
# 本文はコマンドに直接書かれることも、ファイルで渡されることもあるため、両方を調べる。
set -euo pipefail

INPUT=$(cat)

# GitHub に本文を送りうるコマンドだけを対象にする
if ! jq -e '.tool_input.command // "" | test("(^|[^\\w./-])(gh\\s+(pr|issue|api|release)|git\\s+commit)\\b")' <<<"$INPUT" >/dev/null; then
  exit 0
fi
# Markdown 描画 API は投稿せずに描画を確かめるためのもので、リンクにならない書き方をあえて送ることがある。
# 本文に「gh api markdown」と書いただけで素通りしないよう、コマンドの先頭に固定して判定する
if jq -e '.tool_input.command // "" | test("^\\s*gh\\s+api\\s+/?markdown(\\s|$)")' <<<"$INPUT" >/dev/null; then
  exit 0
fi

# 本文を渡すファイルのパス。オプションの値のほか、$(cat パス) と < パス で渡したものも拾う。
# gh api の -F は key=value も受けるため、=@ の後ろだけをパスとして扱う
read -r -d '' EXTRACT_PATHS <<'JQ' || true
def word: "(?:\"[^\"]*\"|'[^']*'|[^\\s\"'()<>|])+";
.tool_input.command // ""
| [scan("(?:^|\\s)(?:--body-file|--notes-file|--file|--input|--field|-F)(?:=|\\s+)(\(word))|\\$\\(\\s*cat\\s+(\(word))\\s*\\)|(?<!<)<(?![<(])\\s*(\(word))")]
| .[][]
| select(. != null)
| gsub("[\"']"; "")
| sub("^[^=]*=@"; "")
JQ

# SHA・#番号 らしい並びを拾い、前後の 1 文字でリンクにならないものを選んで、前後の文字つきで列挙する。
# GitHub はコードの中をリンクにしないため、コードブロックとインラインコードは照合から外す
# （悪い例を引用できるようにするため）。消した跡で前後がつながらないよう空白に置き換える
read -r -d '' FIND_OFFENDERS <<'JQ' || true
gsub("```[\\s\\S]*?```"; "\n")
| gsub("`[^`\\n]*`"; " ")
| . as $text
# 前後の区切りを \b で書かないのは、Oniguruma の \b が日本語も単語の文字として扱い、
# 日本語に接した SHA（まさに検出したいもの）に一致しなくなるため
| match("(?:(?<![0-9A-Za-z_])[0-9a-f]{7,40}|#[0-9]+)(?![0-9A-Za-z_])"; "g")
| ($text[.offset - 1:.offset]) as $before
| ($text[.offset + .length:.offset + .length + 1]) as $after
| select(
    # SHA は直前が全角文字だとリンクにならない（#番号 は直前を問わない）
    ((.string | startswith("#") | not) and ($before | test("[^\\x{00}-\\x{7F}]")))
    # 直後がかな・漢字・全角英数字だとリンクにならない（全角の句読点や閉じ括弧は問題ない）
    or ($after | test("[^\\x{00}-\\x{7F}]") and test("[\\p{L}\\p{N}]"))
  )
| "- " + ($text[([.offset - 8, 0] | max):(.offset + .length + 8)] | gsub("\\s+"; " "))
JQ

CWD=$(jq -r '.cwd // empty' <<<"$INPUT")
TEXT=$(jq -r '.tool_input.command // empty' <<<"$INPUT")
while IFS= read -r path; do
  case "$path" in
    '' | -) continue ;;
    '~/'*) path="$HOME/${path#'~/'}" ;;
    '$HOME/'*) path="$HOME/${path#'$HOME/'}" ;;
    '${HOME}/'*) path="$HOME/${path#'${HOME}/'}" ;;
    /*) ;;
    *) path="${CWD:-$PWD}/$path" ;;
  esac
  # $VAR を含むパスなど、ここで解決できないものは調べずに通す
  if [ -f "$path" ] && [ -r "$path" ]; then
    TEXT+=$'\n'$(cat "$path")
  fi
done < <(jq -r "$EXTRACT_PATHS" <<<"$INPUT")

FOUND=$(jq -Rrs "$FIND_OFFENDERS" <<<"$TEXT")
if [ -z "$FOUND" ]; then
  exit 0
fi

jq -n --arg found "$FOUND" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: ("GitHub は、直前が全角文字の commit SHA と、直後にかな・漢字・全角英数字が続く commit SHA・#番号 を自動リンクにしません（直後の句読点や閉じ括弧は問題ありません）。半角スペースか半角の括弧で区切ってから実行し直してください（例: `コミット 5afce9db42 で直した。`、`直した (5afce9db42)。`、`#123 で直した`）。SHA や #番号 でない英数字が引っかかった場合も、和欧間に半角スペースを入れれば通ります。\n該当箇所:\n" + $found)
  }
}'
