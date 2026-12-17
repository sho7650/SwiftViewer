# リファクタリング計画（2026-12-17 監査にもとづく）

監査レポート: 調査記録は Vault の `03_Projects/SwiftViewer/Work Log.md` を参照。

## 決定事項（本人決定、2026-12-17）
- PR 0〜10 まで進める。PR 11（キャッシュ設定の画面、security-scoped bookmarks）は範囲外
- 表示モードは Fit と Fill だけを残し、Actual Size を削除する
- transition の既定の長さは 0.3 秒にそろえる
- 遷移効果のプラグイン化の構想は残す（`ImageTransitionProtocol` は残し、TransitionManager の冗長な部分だけを整理する）
- `SPECIFICATIONS.md` は書き直す

## 進め方
- PR ごとにブランチを作り、前の PR のブランチから積み上げる（`refactor/NN-...`）
- 各 PR で、ビルドとユニットテスト（`-only-testing:SwiftViewerTests`）が通ることを確かめてからコミットする
- push と PR の作成は、本人に確認してから行う

## PR 一覧
- [ ] PR 0 chore: リポジトリの整理（不要ファイルの削除、.gitignore の修正、CLAUDE.md と SPECIFICATIONS.md の更新、Obsidian の 1 行の追加）
- [ ] PR 1 fix/chore: ソートの二重実行の修正、デッドコードと購読者のいない通知 5 本の削除
- [ ] PR 2 test: テストの土台（Mock をテストターゲットへ移す、Mock と実装のずれの解消、テスト用 UserDefaults の分離、中身のないテストの削除、MainActor の警告の解消）
- [ ] PR 3 refactor: 設定の既定値と範囲を 1 か所に集める（transition は 0.3 秒）
- [ ] PR 4 refactor+fix: SettingsManager を @MainActor @Observable にする。SettingsView を Form と @Bindable で作り直す
- [ ] PR 5 refactor+fix: リピートと表示モードの正本を 1 か所にする（Actual Size は削除）。NotificationCenter のバスを全廃する
- [ ] PR 6 refactor: composition root を 1 つにまとめる。VM の生成を View の外に出す。`.shared` を直接参照しない
- [ ] PR 7 refactor: ウィンドウ制御を注入する。全画面の状態を AppKit の通知と同期する。メニューのチェックを標準の表示にする
- [ ] PR 8 perf: デコードを取り消せるようにし、優先度を分ける。デコードサイズを適正にする。フォルダ読み込みの競合を防ぐ。stat の二重呼び出しをやめる
- [ ] PR 9 perf: GIF の再生方式を置き換える（メインスレッドでの全フレームのデコードをやめる）
- [ ] PR 10 refactor: ImageGalleryView と SettingsView をファイルに分ける。アクセシビリティを整える。非推奨 API を置き換える

## レビュー
（各 PR が終わるたびに追記する）
