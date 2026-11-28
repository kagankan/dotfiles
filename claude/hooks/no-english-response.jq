# Claude の応答が英語主体なら、日本語で書き直させる hook。jq -c -f で使う。
# - Stop: 最後の応答を見て、英語主体なら終了を止めて差し戻す
# - PreToolUse: デスクトップアプリの「次の一手」の箱（wrap_up）の文言を見て、英語主体なら呼び出しを拒否する
#   （箱の文言は Stop の last_assistant_message に入らないため、別に見る）

# コードブロック・インラインコード・Markdown リンク・URL・表と引用の行は数えない。
# 英語のコマンドや識別子、英文の引用が多いだけの日本語の応答を、差し戻さないため。
# 英字数ではなく英単語数で比べるのは、長い英単語が数個混ざっただけの短い日本語の応答を差し戻さないため。
# 数えるのに gsub で残りを消さず scan で拾うのは、gsub だと長い英文で数秒かかるため。
def english:
  gsub("```[\\s\\S]*?```|`[^`\n]*`|\\[[^\\]]*\\]\\([^)]*\\)|https?://\\S+"; "")
  | gsub("(?m)^[|>].*$"; "")
  | ([scan("[A-Za-z][A-Za-z0-9_'.-]*")] | length) as $words
  | ([scan("[\\p{Hiragana}\\p{Katakana}\\p{Han}ー]")] | length) as $ja
  # 「OK」「Done」程度の短い返事は見逃す
  | $words >= 5 and $words > $ja;

if .hook_event_name == "Stop" then
  # 差し戻しは 1 ターン 1 回まで。書き直しがまた英語でも、そこで終わらせる
  if (.stop_hook_active | not) and (.last_assistant_message // "" | english) then
    {
      decision: "block",
      reason: "直前の応答が英語で書かれています。ユーザーは日本語での応答を求めています。同じ内容を日本語で書き直して出してください。言い訳や原因の説明は書かないこと。ユーザーが英語での出力を求めていた場合や、すでに日本語で書けていた場合は、書き直さずに一言だけ返して終えること。"
    }
  else empty end
elif .hook_event_name == "PreToolUse" then
  if ([.tool_input.recap, .tool_input.ask] | map(strings) | any(english)) then
    {
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: "次の一手の箱（recap・ask）が英語で書かれています。ユーザーは日本語での応答を求めています。日本語で書き直して、もう一度呼んでください。"
      }
    }
  else empty end
else empty end
