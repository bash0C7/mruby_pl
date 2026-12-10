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
