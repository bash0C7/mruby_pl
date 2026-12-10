# iOS の土台確認（M0'）— 2026-12-11

R2P2-darwin（`~/ghq/github.com/bash0C7/R2P2-darwin`、main `b45663d`）の repl example を、素のまま iOS Simulator 向けにビルドした記録。

## わかったこと

- **`rake ios` はそのままでは通らなかった。** 上流の picoruby（`vendor/picoruby` は `fd3da8ed`）が、mruby-compiler の prism を `lib/prism` から `vendor/prism` に移し、生成ヘッダ（`prism/ast.h` など）を `build/prism/include` に置くようになっていた。R2P2-darwin の `project.yml` が古いパスしか見ていなかったため、`picoruby_bridge.c` のコンパイルが `'prism.h' file not found` で止まった。
  - R2P2-darwin のブランチ `fix/prism-vendor-include`（`0daaa81`）で、全 example の `project.yml` と `build_config/recompile_arm64_32.rb` に新しい2つのパスを足した。古いパスは残してある。これで `rake ios:repl:gen ios:repl:build` は通る。push はしていない。
- **libmruby.a（ios-repl-sim）に入っている gem**: `mruby-eval`、`mruby-binding`、`picoruby-sandbox`、`mruby-io`、`mruby-sprintf`、`picoruby-require` はある。**`mruby-catch` は無い**（Racc のランタイムが使う）。M1 で build_config に足す。
- **Simulator の起動はまだ確かめていない。** この Mac には使える iOS Simulator の runtime が無かった（`xcrun simctl list devices available` が空、iOS 26.5 は Unavailable、SDK は 27.2）。runtime を入れてから `rake ios:repl:run` と `ios:repl:observe` を回す。
- R2P2-darwin の `.ruby-version` は 4.0.5 だが手元に無いので、`RBENV_VERSION=4.0.9` で動かした（README のとおり Ruby 2.7 以上なら動く）。

## まだ確かめていないこと

- Simulator で repl が起動し、`parity: ALL OK` が出ること
- `repl_eval` の中で入れ子の `eval` が動くこと（ppism は生成した Ruby を `eval` する）

## 2026-12-11 夜: Simulator で Perl が動いた

- Simulator runtime: iOS 27.2(`xcodebuild -downloadPlatform iOS`)、iPhone 18 Pro。
- `rake ios:repl:observe`(Ruby モード)は ok。`parity: ALL OK`(interp / AOT / GPU)が出る。
- 入れ子の eval(`puts eval("1 + 2")`)は repl_eval のタスクの中でも動く(R2P2-darwin の `rake smoke:ppism`)。
- R2P2-darwin(ブランチ fix/prism-vendor-include、push していない)に以下を足した:
  - build_config の ios-repl-sim / -device に mruby-catch と picoruby-ppism(`PPISM_DIR` で差し替えできる)
  - ContentView に Ruby / Perl の切り替えと parser(descent / racc / lrama)の選択を追加。起動引数 `--perl --parser=lrama` でも選べる
  - Perl のソースは `Ppism.demo(<<'PPISM_PERL', :lrama)` のヒアドキュメントで包む。終端の行がソースに含まれていれば `_` を足して避ける(Swift 版と Ruby 版の一致をテストで確認)
  - `rake smoke:ppism`: ホストの picoruby で repl_eval を通し、fixture 11本 × 3方式を perl の出力と比べる → 33/33 PASS
  - `rake ios:repl:observe_perl`: Simulator で Perl モードを3方式とも起動 → すべて ok
- 見つかって直したもの:
  - picoruby には mruby-bigint が無い。Runtime の `UV_MAX` の整数リテラルが読み込み時に RangeError になり、Runtime のメソッドが一つも定義されていなかった。ホストのテスト用 mruby も bigint を外して条件をそろえた
  - `UITextView.appearance().smartQuotesType` は UIKit の assert で落ちる。曲がった引用符は実行前に置き換える方式にした
- 画面: `docs/images/ios-repl-perl-lrama.png`
- 残っている制約: Integer だと推定された変数どうしの `+` / `-` は素の Ruby で出すので、64bit を超えると RangeError になる(Perl なら浮動小数点数に移る)

## 2026-12-11 明け方: 新しい構文まで3方式で

- 見本の Perl を 5.40 の class / field / method、ハッシュ、正規表現、map を使うものに差し替えた（R2P2-darwin 403a4f4）。
- `rake ios:repl:observe ios:repl:observe_perl`: Ruby モードと Perl（descent / racc / lrama）がすべて ok。
- `rake smoke:ppism_probes`（picoruby、3方式）: 296/302 前後で perl と一致。ホストとの差は stderr を出力にまとめる warn だけ。
- 画面: `docs/images/ios-repl-perl-modern.png`。出力は変換後の Ruby の下にあるので、デモではスクロールが要る（並びを入れ替えるかは要検討）。

## 2026-12-11 朝: 実行結果を先に

- デモの表示を「# Output → 実行結果 → # Ruby (parser) → 変換後の Ruby」の順に変えた（スクロールなしで結果が見える）。
- `rake ios:repl:observe ios:repl:observe_perl`: Ruby モードと Perl（descent / racc / lrama）がすべて ok。
- `rake smoke:ppism_probes`（picoruby、3方式）: 301/302。残る差は warn の stderr だけ。
- 画面: `docs/images/ios-repl-perl-modern.png` を撮り直した（lrama）。
