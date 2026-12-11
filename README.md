# mruby_pl — Perl on PicoRuby

Perl のサブセットを、PicoRuby（mruby VM）のバイトコードにして動かす。
gem の名前は **picoruby-ppism**（prism が Ruby のパーサなら、ppism は Perl のパーサ）。

```
Perl ソース
  → Ppism::Lexer（トークン列。3方式で共有）
  → パーサ（:descent 手書き再帰下降 / :racc Racc 生成 / :lrama Lrama 生成の C）
  → Perl の木（Array の入れ子。3方式で同じ木）
  → Ppism::Emitter（名前の解決 → 整数の推定 → Ruby ソース）
  → prism + mruby の codegen（既存のものをそのまま借りる）
  → irep → mruby VM
```

Ruby のソースを中間言語にしているので、バイトコードの生成は PicoRuby が持っている
コンパイラをそのまま使える。生成された Ruby は読めるので、変換の様子をそのまま見せられる。

## 使い方

```ruby
Ppism.parse(src, parser: :lrama)   # => Ppism::ParseResult（#value が木、#errors）
Ppism.to_ruby(src)                 # => Ruby のソース
Ppism.run(src, parser: :racc)      # 実行する
Ppism.demo(src, :descent)          # 実行結果と変換後の Ruby を表示（iOS の REPL 用）
```

## 開発

タスクランナーは [picorake](https://github.com/bash0C7/picorake)。

```sh
picorake test       # ホストの mruby（bigint なし。picoruby と同じ条件）を作って全テスト
picorake coverage   # Perl のどこまでを動かせるかを測り、docs/perl-coverage.md を書き直す
picorake generate:racc / generate:lrama   # 文法を変えたときに生成し直す
```

- 正解は `/usr/bin/perl` の出力。fixture（`test/fixtures`）と coverage の probe（`test/coverage/probes`）を perl と突き合わせる。
- 3方式が同じ木を返すことは `test/parity` で確かめる。約束事は `docs/parser-contract.md`。

## Perl のカバレッジ

[docs/perl-coverage.md](docs/perl-coverage.md) に、perldoc（5.42）の分野ごとの対応表がある。

## iPhone・iPad・Mac で動かす

[R2P2-darwin](https://github.com/bash0C7/R2P2-darwin) の REPL アプリに組み込んでいる。
Ruby / Perl と、パーサ3方式を画面で切り替えられる。結果は Output（プログラムが出したもの）と
Ruby（Perl がなった Ruby）に分けて出し、Output には成否と実行時間を添える。

<img src="docs/images/ios-repl-perl-modern.png" alt="iPhone の Simulator で Perl 5.40 の class を動かしたところ" width="260"> <img src="docs/images/ipad-repl-perl.png" alt="iPad では左に Perl、右に Output と Ruby が並ぶ" width="420">

Mac では同じ iPad のコードを Mac Catalyst で動かす（Xcode に Apple ID が無くても起動できる）。
R2P2-darwin で `rake ios:repl:mac:all`、Perl で始めるなら `APP_LAUNCH_ARGS=--perl rake ios:repl:mac:run`。
詳しい勘所は R2P2-darwin の `examples/ios/repl/README_jp.md` にある。

記録は `docs/notes/2026-12-ios-baseline.md`。

## AOT（Perl をネイティブに）

変換後の Ruby に Runtime を埋め込んで1枚にし、[spinel](https://github.com/matz/spinel) でネイティブの実行ファイルにする。

```
picorake aot:bench                 # examples/aot/fib.pl を perl・mruby・spinel で比べる
picorake aot:build PL=prog.pl      # build/aot/prog を作る
```

spinel は R2P2-darwin の `rake aot:setup` が `build/aot/spinel` に用意したものを使う（`SPINEL=` で差し替えられる）。

iOS のアプリに載せるときは、実行ファイルではなく [suppify](https://github.com/bash0C7/suppify) で mrbgem にする。
`ruby tools/aot.rb kernel prog.pl DIR` が suppify に渡す `DIR/prog_pl.{rb,rbs}` を書く。
Perl のプログラム全体が、呼ぶと出力を String で返す `prog_pl` になり、元の Perl は `prog_pl_source` で取れる
（ほかのメソッドは書き出さない）。R2P2-darwin の REPL は、これと `Ppism.capture`（インタプリタの出力を String で返す）を並べて、
出力の一致と時間を比べる。

fib(32) の実時間（Apple Silicon の Mac、2026-12-11）:

| 実行 | 時間 |
|---|---:|
| perl 5.34 | 0.57s |
| ppism（ホストの mruby VM） | 1.30s |
| ppism + spinel | 0.36s |

サブの引数と戻り値が整数だと分かると素の Ruby の演算で出すので、spinel の型推論もそのまま効く。
ただし素の `+` / `-` を出すのは、片方が小さい整数リテラルのときだけ（`$i++`、`$n - 1` など）。
変数どうしの和（fib の戻り値）は 64bit を超えうるので Runtime.add に任せ、Perl と同じく UV か浮動小数点に移る。
