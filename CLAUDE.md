# CLAUDE.md

## リポジトリ概要

個人の dotfiles。macOS と WSL で使う設定ファイルを管理している。
`mise bootstrap` で `~/.claude/` や `~/.config/` 配下に symlink を張って適用する。
適用対象は `mise.toml` の `[dotfiles]` で宣言し、WSL 向けの差分は `mise.wsl.toml` で上書きする。

**作業前に `README.md` を読むこと。** ディレクトリ構成の規約（先頭 dot の使い分け）や、settings.json のテンプレート化・マシン固有設定の運用ルールは README に書いてある。

## ディレクトリ構成

配布物はツール名のディレクトリでフラットに置く。配置先は `mise.toml` の `[dotfiles]` が定義する。

- `claude/` — Claude Code のユーザーレベル設定（`~/.claude/` に配布する共有テンプレ）
  - `claude/settings.json` — 全マシン共通のベース（symlink せず、マージして `~/.claude/settings.json` を生成する）
  - `claude/settings.wsl.json` — WSL 差分レイヤー（`mise.wsl.toml` がマージ元に足す）
  - `claude/settings.machine.json` — マシン固有設定のテンプレ（`~/.claude/settings.machine.json` に copy-once）
  - `claude/merge-settings.jq` — 上記レイヤーを重ねる jq プログラム
  - `claude/hooks/` — 通知音スクリプト等
  - `claude/scripts/` — CLAUDE.md やシェルから呼ぶスクリプト（`session-dir.sh`、`notify-toggle.sh` 等）
  - `claude/skills/<skill 名>/` — Claude Code の skill（skill ごとにディレクトリ単位で `~/.claude/skills/<skill 名>` へ symlink する）
  - `claude/CLAUDE.md` — 全プロジェクト共通の指示書（symlink 先: `~/.claude/CLAUDE.md`）
  - `claude/CLAUDE.local.md` — マシン固有の指示書テンプレ（共通側が `@CLAUDE.local.md` で読み込む）
- `git/` — グローバル gitignore（→ `~/.config/git/ignore`）
- `karabiner/` — Karabiner-Elements の設定、外部キーボード向けリマップ（→ `~/.config/karabiner/`）
- `mozkey/` — 日本語入力 Mozkey のキー設定のメモと、ひらがなに固定する語のユーザー辞書（bootstrap では配布しない。理由と取り込み方は `mozkey/README.md`）
- `raycast/<拡張名>/` — Raycast の拡張（symlink では配布しない。各拡張の README の手順で Raycast に読み込む）
- `zsh/` — シェル設定の共通部分（`zsh/zshrc-shared.zsh` → `~/.config/zsh/shared.zsh`。`~/.zshrc` はツールが自動追記するため管理外にし、そこから source する）
- `wsl/` — WSL のグローバル設定（Windows 側に置くファイルのため手動で配置）
- `mise.toml` — dotfiles の適用定義（`[dotfiles]`、`[env]`、`[tasks.bootstrap]`、`[tasks.dotfiles-status]`）
- `mise.wsl.toml` — WSL 用の上書き設定（`mise bootstrap -E wsl` でマージされる）

## 規約

- コメント・説明は日本語で書く（コード中のコメント、スクリプトの echo、description フィールド等すべて）
- `claude/` 配下のファイルは共有テンプレとして機能するため、スクリプトが参照するファイル（許可リスト等）も空テンプレの状態で含める
- マシン固有の設定ファイル（`main-branch-allowed-repos.txt`、`hooks/project-name.sh`、`settings.machine.json`、`CLAUDE.local.md`）は symlink にせず、`mise.toml` の `[tasks.bootstrap]` で「存在しない場合のみテンプレからコピー」する（マシン側の編集を上書きしないため）
- マシン固有ファイルは repo 内ではなく `~/.claude/` 側に置く。repo を消して clone し直してもマシン固有設定が残るようにするため
- Claude Code のアカウント切り替え（`~/.claude-profiles/<プロファイル>`）はマシン側のオプトインで、`~/.config/mise/config.toml` の `[env] CLAUDE_PROFILES` が宣言する。repo 側で宣言すると 1 マシン 1 アカウントのマシンにも波及するため
  - hooks やスクリプトを足すときの参照パスは `$HOME/.claude/...` で書く。プロファイルに配るのは Claude Code が設定ディレクトリ直下からしか読まないもの（`CLAUDE.md`、`skills/`、`settings.json`）だけに留める
- ほかのマシンで変更を取り込む（pull して適用し直す）ときに気をつけること・行うべき手順があれば、コミットメッセージに書く。複数のマシンで共有しており、取り込む側は diff だけでは手順に気づけないため

## 注意事項

- main ブランチへの直接コミットが許可されている（`~/.claude/main-branch-allowed-repos.txt` で除外済み）
- `claude/` 内のファイルはこのリポジトリのプロジェクト設定ではなく、symlink 経由で `~/.claude/` に配置する共有テンプレ
- **このリポジトリは外部公開・複数マシンで共有する前提のため、以下の情報を含めない。** 作業時・コミット前に確認すること
  - 特定の組織・会社の名称やドメイン
  - 特定のリポジトリ名・プロジェクト名
  - 個人を特定できる情報（メールアドレス、アカウント ID 等）
  - 内部 URL・内部システムのホスト名
  - これらの情報が必要な設定はマシン固有ファイル（`CLAUDE.local.md`、`settings.machine.json` 等）に置く

## Karabiner 設定の編集

- `device_if` 条件で外部キーボード接続時のみ適用するルールを書いている
- デバイスの `vendor_id` / `product_id` は Karabiner-EventViewer で確認できる
- 既存のデバイス ID:
  - `vendor_id: 7247, product_id: 99` — 外部キーボード 1
  - `vendor_id: 9354, product_id: 33639` — 外部キーボード 2
- `simple_modifications`（Ctrl↔Cmd スワップ）が先に評価され、その結果に対して `complex_modifications` が適用される
