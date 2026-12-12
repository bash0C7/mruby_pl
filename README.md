# mruby.pl — Perl on PicoRuby

Perl を、PicoRuby（mruby VM）のバイトコードにして動かす。
gem の名前は **mruby-ppism**（prism が Ruby のパーサなら、ppism は Perl のパーサ）。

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

| 向き | 何をする | どこで動く |
|---|---|---|
| Perl → Ruby | Perl を Ruby にして PicoRuby の VM で動かす（パーサは3方式） | ホストの mruby、iPhone・iPad・Mac の REPL |
| Perl AOT | 変換後の Ruby を spinel でネイティブにする | ホストの実行ファイル、REPL の Perl AOT（fib(32) が7倍速） |
| Ruby → Perl | Ruby を Perl のソースにする（逆向き。往復もできる） | ホストの CRuby、ホストの mruby、iPhone・iPad・Mac の REPL |

- Perlの対応範囲: perldoc（5.42）の分野ごとのprobeが、3方式とも全部通る。[docs/perl-coverage.md](docs/perl-coverage.md)
- テスト: `picorake test`。正解は `/usr/bin/perl` と `ruby` の出力。CI（`.github/workflows/test.yml`）が macOS と Linux で回す。

<img src="docs/images/ios-repl-perl-modern.png" alt="iPhone の REPL で Perl 5.40 の class を動かしたところ" width="200"> <img src="docs/images/ios-repl-perl-aot.png" alt="Perl AOT: fib(32) をインタプリタとネイティブで走らせ、出力が一致して7.2倍" width="200"> <img src="docs/images/ios-repl-rake.png" alt="Rake: アプリ内の Rakefile を picorake が走らせる" width="200"> <img src="docs/images/ios-repl-r2p.png" alt="Ruby→Perl: iPhone の上で Ruby を Perl に変換し、Ruby を実行した出力を出す" width="200">

## 使い方

```ruby
Ppism.parse(src, parser: :lrama)   # => Ppism::ParseResult（#value が木、#errors）
Ppism.to_ruby(src)                 # => Ruby のソース
Ppism.run(src, parser: :racc)      # 実行する
Ppism.capture(src, parser: :lrama) # 実行して、出力を表示せずに String で返す
Ppism.demo(src, :descent)          # 実行結果と変換後の Ruby を表示（iOS の REPL 用）
```

## ファイルの置き場所

| 場所 | 中身 |
|---|---|
| `lib/ppism.rb` | 入口。`Ppism.run` などの API と、部品の `require_relative` の並び（PicoRuby 向けの mrbgem もこの並びで組み込む） |
| `lib/ppism/` | 部品。直下は1ファイルに1つの定数で、名前は定数に合わせる（`lexer.rb` が `Lexer`、`int_inference.rb` が `IntInference`）。`runtime/` と `ruby_to_perl/` は、大きな定数（`Runtime`、`RubyToPerl::Emitter`、`RubyToPerl::Types`）を責務ごとのファイルに分けて開き直す。CRuby と PicoRuby で同じファイルを使う |
| `ppism.gemspec` | rubygem。`gem "ppism", path: "/path/to/mruby_pl"` で使える。Lrama のパーサは無い |
| `lib/ppism/ruby_to_perl*` | Ruby → Perl（`require "ppism/ruby_to_perl"`。PicoRuby では mruby-ppism-r2p） |
| [`mruby-ppism/`](mruby-ppism/README.md) | PicoRuby に組み込む mrbgem。Lrama のパーサ（C）と、`lib/ppism` を irep にまとめる設定 |
| [`mruby-prism-ast/`](mruby-prism-ast/README.md) | PicoRuby で `PrismAST.parse` を使う mrbgem（CRuby の `Prism.parse` と同じ木）。mruby-compiler の prism の木を Ruby のオブジェクトにする |
| [`mruby-ppism-r2p/`](mruby-ppism-r2p/README.md) | PicoRuby で Ruby → Perl を動かす mrbgem（`lib/ppism/ruby_to_perl*` を irep にまとめる） |
| `grammar/perl_racc.y` | Racc の文法（`lib/ppism/racc_parser.rb` を生成する） |

## 開発

タスクランナーは [picorake](https://github.com/bash0C7/picorake)。

```sh
picorake vendor     # picoruby・spinel-mrbgem・spinel を vendor.yml の commit で vendor/ に揃える
picorake test       # ホストの mruby（bigint なし。picoruby と同じ条件）を作って全テスト
picorake coverage   # Perl のどこまでを動かせるかを測り、docs/perl-coverage.md を書き直す
picorake generate:racc / generate:lrama   # 文法を変えたときに生成し直す
```

- 外から借りるものは `vendor/`（git の管理外）に置き、commit は `vendor.yml` で決める。repo の外の path には頼らない。
  `picorake vendor` は commit が合っていれば何もせず、違えばその commit だけを取ってくる（picoruby は submodule も）。
  spinel の commit は spinel-mrbgem の `spinel.pin` に従う。`mruby:build` と `aot:build` は先に `vendor` を通す。
- 正解は `/usr/bin/perl` の出力。fixture（`test/fixtures`）と coverage の probe（`test/coverage/probes`）を perl と突き合わせる。
- 3方式が同じ木を返すことは `test/parity` で確かめる。約束事は `docs/parser-contract.md`。

## Ruby → Perl（逆向き）

Ruby を Perl のソースにする。ホストの CRuby で動く（Ruby の構文解析は prism gem）。
PicoRuby でも、同じコードが [mruby-prism-ast](mruby-prism-ast/README.md) の木で動く（[mruby-ppism-r2p](mruby-ppism-r2p/README.md)）。
正解は「変換した Perl を `/usr/bin/perl` で動かした出力 == 元の Ruby の出力」。

```sh
picorake r2p RB=prog.rb                 # Perl を出す（ruby tools/r2p.rb prog.rb と同じ）
picorake r2p:check RB=prog.rb           # ruby と perl で動かして出力を並べる
picorake r2p:round_trip PL=prog.pl      # Perl → Ruby（ppism）→ Perl。元の Perl と出力を比べる
picorake r2p:mruby_parity               # r2p のテストの Ruby を全部 mruby でも変換し、CRuby と同じ Perl になるか比べる
```

```ruby
Ppism::RubyToPerl.convert(src)   # => Perl のソース（require "./lib/ppism/ruby_to_perl"）
Ppism::RubyToPerl.demo(src)      # Perl を表示してから、元の Ruby を実行した出力を表示（iOS の REPL 用）
```

- 型をプログラム全体で推論して、`+` と `.`、`==` と `eq` などを出し分ける。型が1つに決まらない式は、違う Perl を黙って出さずにエラーにする（行番号つき）。
- 配列とハッシュはリファレンスで持つ（Ruby と同じく共有される）。ハッシュは挿入順を保つ tie。
- Ruby と Perl で結果が違う所（整数の割り算、浮動小数点の表示、`puts` の改行、`inspect`）は、使った分だけ補助の sub を末尾に足す。
- 範囲: 変数、算術、文字列、配列、ハッシュ、範囲、`if / unless / case / while / until / loop`、`each / map / select / times / upto`、トップレベルの `def`、`puts / print / p / format`。
- 範囲（クラス）: `attr_reader / attr_accessor`、`initialize`、インスタンス変数、インスタンスメソッドと演算子の定義、`def self.foo`、単一継承と `super`。Perl の package と bless したハッシュリファレンスになる。
- 範囲（ブロック）: `yield`、`block_given?`、`&block` と `block.call`。ブロックは最後の引数のコード参照になる。
- 範囲（例外）: `raise`、`begin / rescue / else / ensure`、メソッド全体の `rescue`、`retry`、`x rescue y`、`StandardError` を継いだ独自例外。`die` する例外オブジェクトと `eval { ...; 1 }` になる。
- モジュール、Proc / lambda、可変長・キーワード引数、正規表現、64bit を超える整数は範囲外。
- 往復: ppism が Perl から出した Ruby（`Ppism::Runtime.*` を呼ぶ）を Perl に戻す。`test/fixtures/*.pl` の全部で出力が元と同じになる。
- デモの Ruby は `test/r2p/fixtures/`。設計は `docs/plans/2026-12-11-ruby-to-perl-design.md`。

## Perl のカバレッジ

[docs/perl-coverage.md](docs/perl-coverage.md) に、perldoc（5.42）の分野ごとの対応表がある。

## perlとの違い

- 文字列は、`use utf8`の有無にかかわらず、UTF-8の文字の並びとして扱う（perlの`use utf8`ありと同じ）。
  `use utf8`なしのperlとは、ASCII以外の文字を含む文字列で、`length`、`ord`、`lc`、`uc`、`reverse`、`substr`、正規表現の結果が違う。
  例: `length("日本")`はperlが6、ppismが2。

## iPhone・iPad・Mac で動かす

[R2P2-darwin](https://github.com/bash0C7/R2P2-darwin) の REPL アプリ（examples/ios/repl）に組み込んでいる。
画面の上で5つを切り替える。

| 言語 | 何を見せるか |
|---|---|
| Ruby | PicoRuby そのもの（インタプリタ・AOT・GPU のベンチ） |
| Perl | Perl を書いて Run。Output（プログラムが出したもの）と Ruby（Perl がなった Ruby）を分けて出す。パーサは descent / racc / lrama から選ぶ |
| Perl AOT | アプリに焼き込んだ Perl（fib(32)）を、インタプリタとネイティブの両方で走らせ、出力の一致と速さを比べる |
| Ruby→Perl | Ruby を書いて Run。端末の上で Perl に変換し、Output（Ruby を実行して出たもの）と Perl（Ruby がなった Perl）を分けて出す |
| Rake | アプリ内の Rakefile を [picorake](https://github.com/bash0C7/picorake) で走らせる（タスクの一覧、実行順、実行） |

Output には成否と実行時間を添える。iPad と Mac では左に編集、右に Output と Ruby が並ぶ。

<img src="docs/images/ipad-repl-perl.png" alt="iPad では左に Perl、右に Output と Ruby が並ぶ" width="480">

Mac では同じ iPad のコードを Mac Catalyst で動かす（Xcode に Apple ID が無くても起動できる）。
R2P2-darwin で `rake ios:repl:mac:all`、Perl で始めるなら `APP_LAUNCH_ARGS=--perl rake ios:repl:mac:run`。
ビルドの手順と勘所は R2P2-darwin の `examples/ios/repl/README_jp.md` にある。
Perl AOT の gem はビルドの生成物なので、iOS をビルドする前に R2P2-darwin で `rake aot:setup aot:regen` を通す。

記録は `docs/notes/2026-12-ios-baseline.md`。

## AOT（Perl をネイティブに）

変換後の Ruby に Runtime を埋め込んで1枚にし、[spinel](https://github.com/matz/spinel) でネイティブの実行ファイルにする。

```
picorake aot:bench                 # examples/aot/fib.pl を perl・mruby・spinel で比べる
picorake aot:build PL=prog.pl      # build/aot/prog を作る
```

spinel は `vendor/spinel` のものを使う（`picorake vendor` が用意する）。

iOS のアプリに載せるときは、実行ファイルではなく [spinel-mrbgem](https://github.com/bash0C7/spinel-mrbgem) で mrbgem にする。
`ruby tools/aot.rb kernel prog.pl DIR` が spinel-mrbgem に渡す `DIR/prog_pl.rb` を書く。
Perl のプログラム全体が、呼ぶと出力を String で返す `ProgPl.run` になり、元の Perl は `ProgPl.source` で取れる
（spinel-mrbgem には `ProgPl.run ProgPl.source` を渡す）。R2P2-darwin の REPL は、これと `Ppism.capture`（インタプリタの出力を String で返す）を並べて、
出力の一致と時間を比べる。

REPL の Perl AOT の画面では、iPhone の Simulator で fib(32) がインタプリタ 1.28s、ネイティブ 0.18s（7.2倍）。

fib(32) の実時間（Apple Silicon の Mac、2026-12-11）:

| 実行 | 時間 |
|---|---:|
| perl 5.34 | 0.57s |
| ppism（ホストの mruby VM） | 1.30s |
| ppism + spinel | 0.36s |

サブの引数と戻り値が整数だと分かると素の Ruby の演算で出すので、spinel の型推論もそのまま効く。
ただし素の `+` / `-` を出すのは、片方が小さい整数リテラルのときだけ（`$i++`、`$n - 1` など）。
変数どうしの和（fib の戻り値）は 64bit を超えうるので Runtime.add に任せ、Perl と同じく UV か浮動小数点に移る。
