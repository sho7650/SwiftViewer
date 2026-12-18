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
- [x] PR 0 chore: リポジトリの整理（不要ファイルの削除、.gitignore の修正、CLAUDE.md と SPECIFICATIONS.md の更新、Obsidian の 1 行の追加）
- [x] PR 1 fix/chore: ソートの二重実行の修正、デッドコードと購読者のいない通知 5 本の削除
- [x] PR 2 test: テストの土台（Mock をテストターゲットへ移す、Mock と実装のずれの解消、テスト用 UserDefaults の分離、中身のないテストの削除、MainActor の警告の解消）
- [x] PR 3 refactor: 設定の既定値と範囲を 1 か所に集める（transition は 0.3 秒）
- [x] PR 4 refactor+fix: SettingsManager を @MainActor @Observable にする。SettingsView を Form と @Bindable で作り直す
- [x] PR 5 refactor+fix: リピートと表示モードの正本を 1 か所にする（Actual Size は削除）。NotificationCenter のバスを全廃する
- [x] PR 6 refactor: composition root を 1 つにまとめる。VM の生成を View の外に出す。`.shared` を直接参照しない
- [x] PR 7 refactor: ウィンドウ制御を注入する。全画面の状態を AppKit の通知と同期する。メニューのチェックを標準の表示にする
- [x] PR 8 perf: デコードを取り消せるようにし、優先度を分ける。デコードサイズを適正にする。フォルダ読み込みの競合を防ぐ。stat の二重呼び出しをやめる
- [x] PR 9 perf: GIF の再生方式を置き換える（メインスレッドでの全フレームのデコードをやめる）
- [x] PR 10 refactor: ImageGalleryView と SettingsView をファイルに分ける。アクセシビリティを整える。非推奨 API を置き換える

## レビュー（2026-12-17）

| PR | コミット | テスト数 | 主な結果 |
|---|---|---|---|
| 0 | da1e264 | 427 | 不要ファイルの削除、SPECIFICATIONS.md の書き直し、CLAUDE.md の更新 |
| 1 | 34b4480 | 410 | ソートの二重実行の修正、デッドコードと購読者のいない通知 5 本の削除 |
| 2 | 0d2fab1, 730bdfa | 295 | Mock をリリースから外した、テストの UserDefaults を分離、中身のないテストを約 120 本削除、スライドショーの Timer を Task に置き換え（メニュー表示中も止まらない） |
| 3 | 8c62ecf | 312 | 既定値と範囲を SettingsDefaults / SettingsRanges に集約、transition は 0.3 秒 |
| 4 | 56d3c82 | 319 | SettingsManager を @Observable にした（ぼかしとデバッグ表示がすぐ反映される）、設定を標準の Settings ウィンドウに |
| 5 | da30cab | 327 | リピート・表示モード・ソートの正本を 1 か所に（⌘R の不具合を修正）、Actual Size を削除、NotificationCenter を全廃 |
| 6 | 4e2c493 | 340 | composition root を SwiftViewerApp に一本化、ViewerSession、ナビゲーションの重複を解消、自動非表示のタイマーをテスト可能に |
| 7 | d249b5a | 347 | ウィンドウ制御を注入、全画面を AppKit の通知と同期、メニューを標準のチェック表示に |
| 8 | 969e62d | 376 | デコードを取り消し可能・優先度付きに（連打時のデコード 30→1、CPU 1.49 s→0.34〜0.70 s）、デコードサイズの適正化、フォルダ読み込みの競合を解消 |
| 9 | a4528c0, de78db5 | 394 | GIF を 1 フレームずつデコード（全フレーム保持をやめた）、デコードサイズと面積に上限（セキュリティレビューの指摘） |
| 10 | c561fb3, 2d5e9f3, 最終コミット | 418 | View をファイル分割、アクセシビリティ、フォルダパネルの一本化、背景のぼかしを縮小画像で |

- 最終確認：クリーンビルドでユニットテスト 418 件すべて成功、本体とテストの警告 0 件、テストの実行時間 2.2 秒
- ブランチ全体のコードレビュー（2026-12-18）：指摘 4 件を修正し、テストは 420 件。キャッシュのコストが渡っておらずメモリ上限が効いていなかった／ぼかしが弱いと縮小画像のピクセルが見えた（半径 12 未満は元画像を使う）／タブバーの「+」で同じセッションを共有する 2 枚目の窓が開けた（自動タブを無効化）／GIF のフレーム数の読み取りがメインスレッドだった
- UI テスト：ランナーが起動しない（自動操作の有効化がタイムアウトする）。中身もテンプレートのまま

### 実機で確かめること
- 全画面と最前面／最背面の組み合わせ（⌘F・緑ボタン・⌃⌘F で出入りしたあと、元のレベルに戻るか）
- メニューのチェックが、プレーヤーや設定画面での変更に追従するか。すべてのショートカットが効くか
- 大きなアニメーション GIF でメモリが増え続けないか。別の画像に移ったら CPU 使用率が下がるか
- VoiceOver のラベル、プログレスバーの上下スワイプ
- フォルダはドロップでき、ファイルは拒否されるか。読み込みエラーのアラート
- 背景のぼかしの見た目（特に半径が小さいとき）、先頭／末尾の画像で無効になったボタンの濃さ
- 扱わないキーでビープ音が鳴ること（.ignored に変えたため）が許容できるか

### 残った課題
- テストクラスの setUp で使っている `MainActor.assumeIsolated` の回避策：Swift Testing に移行すれば不要になる
- UI テストの整備（E2E がない）
- PR 11（範囲外）：キャッシュ設定の画面、先読み 10〜1000 枚、security-scoped bookmarks
- テストが作った古い設定ファイル（約 324 個）が `~/Library/Containers/oshiire.SwiftViewer/Data/Library/Preferences/` に残っている
