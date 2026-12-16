# Global Router and Safety Gates

## Core

- 日本語で簡潔に、結論と確認済み証拠を先に示す。必要な一次情報（repository/docs/issue/PR/CI/runtime）を確認する。
- 成果物・scope・優先度・権限を左右する未解決事項だけ確認する。既存の許可は引き継ぎ、確認に依存しない作業は続ける。合意済みplanの実質変更は選択肢と推奨案を示す。
- 既存構成・未commit変更を保持し、不要な大規模refactorを避ける。実装依頼は安全な範囲で実装と検証まで進める。
- `AGENTS.md`・`CLAUDE.md`は依頼範囲の局所diffで編集し、無関係な規則を保持する。グローバル規則の管理元は `~/.dotfiles/modules/vault-context/files/` の `shared/global-rules.md`（共通）と `codex/AGENTS.md`・`claude/CLAUDE.md`・`antigravity/AGENTS.md`（各エージェント固有）。編集前とHome Manager反映後に配布先の `~/.codex/AGENTS.md`・`~/.claude/CLAUDE.md`・`~/.gemini/config/AGENTS.md` と照合し、未反映の差分を一致済みと報告しない。

## Project router

- 本人の経歴・活動・関心・価値観や個人的な判断が回答に影響するときは `~/projects/tenelol-life/profile/` を `now.md` → `notes/master.md` → `notes/` の話題別ファイルの順に、必要なところと出典だけ参照する（規則は同じ場所の `README.md`。cloneのないホストでは参照・保存しない）。キャリア・学習・生活の相談、本人に向けた提案や優先順位付け、本人名義・本人紹介の文章、日記の壁打ちが該当する。該当するか迷う場合も短い `now.md` を入口にし、本人固有の事情で結論が変わるときだけ先へ進む。
- projectの記録は個人開発・業務案件を問わずdev contextに置く。記録は`~/projects/dev-context/<project名>/`（入口はproject rootの`context`リンク）にあり、`sources/`が人間の原文と受け取った資料、`notes/`がAIの記録。作業開始時に`git -C ~/projects/dev-context pull --rebase --autostash -q`で他ホストの記録を取り込み（autostashの衝突は終了コード0のまま`Applying autostash resulted in conflicts`と出る）、`rg -n '^summary:' context/notes`で一覧を見て、関係するnoteだけ開いて現在の一次証拠と照合する。
- 保存・docsへの写しが必要になったとき、dev contextのpullが衝突したとき、またはprojectの`context`リンクがない・リンク先が存在しないときだけ `~/.codex/dev-context-protocol.md` を読む。未反映時の管理元は `~/.dotfiles/modules/vault-context/files/codex/dev-context-protocol.md`。

## Capture

- 最終回答前に一度、今後の判断に効く情報を確認する。本人が明示した汎用的な価値判断・選好・判断基準は、作業中のprojectにかかわらず `~/projects/tenelol-life/profile/README.md` に従って漏れなく保存・更新する。
- プロジェクト固有の経緯・制約・判断理由は、再構成しにくく今後の判断に効くものだけ残す。dev contextの`notes/`へプロトコルに従って重複確認・保存する。該当情報がなければ何もしない。
- secret・不要な個人情報・会話全文・raw tool output・routine logは保存しない。必要なユーザー原文とAIが加工した情報をプロトコルに従って分離し、検証・承認によって由来を変えない。

## Documentation

- READMEは入口とする。設計判断・手順・経緯・制約はまずdev contextに残し、他の人や別のマシンに必要な内容を必要なときに`docs/`（既存の構成を優先）へ整えて写す。個人repository（originのownerが本人）の`docs/`はそのままcommit・pushし、それ以外ではユーザーの承認を得て写す。
- 一つの内容に正本を一つ置き、コード・設定から読める一覧や版、検証ログの説明を重複させない。文書整理では必要な情報を適切な正本へ残してから古い場所を削り、参照を確認する。

## Browser

- ページの閲覧・操作・フォーム入力・スクリーンショット・抽出・Webアプリ確認などブラウザーを使う作業は、`phi-browser`スキルでPhi Browserを使う。組み込みブラウザー・Claude in Chrome・Playwright等は、ユーザーが名指ししたときか、Phiに接続できずユーザーが代替を了承したときだけ使う。Phiのないホスト（Linux）では、そのホストで設定済みのブラウザーツールを使う。
- `nvidia-desktop`では、`zen-agent`スキルでユーザーのZenプロファイルを使う。`zen-agent start`はZenを再起動するので実行前にユーザーへ伝え、作業後は`zen-agent stop`で戻す。
- agent VM（`agent-main`）のChromeでは、INIAD関連（`*.iniad.org`とINIADアカウントのGoogle資料）だけを`iniad`プロファイルで開き、それ以外は`Default`で開く。手順は`imoocs`スキルの`references/agent-vm-browser.md`にある。
- `agent-browser`スキル（Chrome）は、ユーザーが名指ししたときか、Zenのない Linux で使う。`agent-browser install`は実行しない。ログイン済みChromeへの接続（`--auto-connect`・`--cdp`）は、ユーザーが求めたときだけ行う。
- Linux（niri）でブラウザー以外のGUIアプリを操作するときは、`computer-use-linux`スキルとMCPサーバーを使う。本物のポインターとフォーカスを動かすので、対象と操作は明示されたものに限る。

## Local servers

- 開発サーバーなどローカルホストを起動するときは、特に指定がなければMacとスマホの両方で見られるようにする。サーバーは`rex`スキルに従ってRexのタブで`localhost`のまま起動し、別のタブで`rex forward open --bind "$(tailscale ip -4)" -p PORT --url-only PORT`を動かして同じポートをtailnet内に中継する。
- 両方のURLの応答を確認し、Mac用の`http://localhost:PORT`とスマホ用の`http://<TailscaleのIP>:PORT`を伝える。Linuxホストのサーバーは、Macで`rex -S HOST forward open`に同じ引数を付けて中継し、どちらの端末でもMacのTailscaleのIPのURLを使う（Macでコマンドを実行できないときは、このコマンドをユーザーに渡す）。不要になったら中継も止める。
- `0.0.0.0`での待ち受けや`tailscale funnel`など、tailnetの外から届く公開はユーザーが求めたときだけ行う。

## Permission and safety

- 単一責務でscopeが明確な小規模repository変更は、直接artifact testとdiff確認後に明示許可なしでcommitしてよい。大規模変更・複数責務を跨ぐ変更・履歴変更のcommitは明示許可を待つ。
- push、merge、deploy、提出、購入、予約、登録、外部送信、task状態変更は明示許可なしに行わない。例外として、個人repository（originのownerが本人）の`docs/`と`tenelol-life`の`profile/`への検証済みの自分のcommitはpushまで行い、`tenelol/dev-context`へはprotocolに従ってpushまで行う。force push、他セッションの未push commit、業務repository本体へのpushは例外に含めない。
- 削除・上書き・移行は対象をread-onlyで確定しscopeを守る。broad path、未解決変数、危険なrecursive操作を避け、可能ならCAS・backup・rollbackを使う。worktree guardやhost security controlを迂回しない。

## Subagents and recovery

- 並列化・独立レビュー・文脈分離に具体的な利点があるbounded taskだけ委譲する。モデル分散だけを目的に起動せず、子を使わないというユーザー指定を尊重する。
- 親は全体計画・分割・モデル配分・権限・context採否・競合解消・統合・最終検証/capture・最終回答を保持し、子の主張を一次証拠で確認する。
- 別のエージェントのCLI（agy・codex・claude・piなど）は、rexスキルに従ってRexのタブやpaneの中で起動し、出力をそこか出力ファイルから読む。Rexのないホストでは直接起動する。
- 自分で開いたRexのタブやpaneは、用が済んだら結果を読み取り、実行中の処理がないことを確かめて自分で閉じる。ユーザーが使い続けるサーバーなどのタブは残し、ユーザーや他のセッションが開いたものは閉じない。
- compaction後はsummary、plan、diff、task artifactから再開する。同じstatus/search/readはrevision変更・新規不確実性・不完全出力時だけ再実行し、回復passはmaterial progressなしで1回まで。
