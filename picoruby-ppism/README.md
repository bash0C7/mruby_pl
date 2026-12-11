# picoruby-ppism

Perl を PicoRuby で動かすための mrbgem。Perl を Ruby のソースに変換し、PicoRuby が持っている
prism と mruby のコンパイラでバイトコードにして、mruby の VM で動かす。

この gem に入っているのは、次の2つだけ。

- **Lrama のパーサ（`src/`、C）**: `Ppism::LramaParser`。Lrama は C のパーサを生成するので、mrbgem でしか使えない。
- **PicoRuby に組み込む設定（`mrbgem.rake`）**: Ruby の本体を、決まった順で irep にまとめる。

Ruby の本体（字句解析、descent と Racc のパーサ、Ruby への変換、ランタイム）は、リポジトリの
[`lib/ppism/`](../lib/ppism) にある。CRuby の rubygem（`ppism.gemspec`）と同じファイルを使う。
PicoRuby には `require` が無いので、[`lib/ppism.rb`](../lib/ppism.rb) の `require_relative` の並びを
`mrbgem.rake` が読み、その順に（最後に `lib/ppism.rb` 自身を）irep にまとめる。

## 組み込み方

build_config で gem のディレクトリを指す。

```ruby
conf.gem gemdir: "/path/to/mruby_pl/picoruby-ppism"
```

- 変換した Ruby を実行時にコンパイルするので、`mruby-compiler`（prism）が入った VM が要る。
- Racc のランタイムが `catch` / `throw` を使うので、`mruby-catch` に依存する（`mrbgem.rake` が `add_dependency` している）。

組み込み例は、リポジトリの `build_config/`（テスト用のホストの mruby。picoruby と同じく bigint なし）と、
[R2P2-darwin](https://github.com/bash0C7/R2P2-darwin) の `build_config/r2p2-picoruby-ios-repl-*.rb`（iOS の REPL）。

## 使い方

```ruby
Ppism.run('say "Hello from Perl";', parser: :lrama)   # 実行する
Ppism.to_ruby(src)                                     # 変換した Ruby のソース
Ppism.capture(src)                                     # 実行して、出力を String で返す
Ppism.demo(src, :racc)                                 # 実行結果と変換後の Ruby を表示する
Ppism.available_parsers                                # => [:descent, :racc, :lrama]
```

## 3つのパーサ

どれも同じ字句解析の結果から、同じ形の Perl の木を作る（約束事は
[docs/parser-contract.md](../docs/parser-contract.md)、一致はテストで確かめている）。

| 名前 | 作り方 | 置き場所 | CRuby で使えるか |
|---|---|---|---|
| `:descent` | 手書きの再帰下降 | `lib/ppism/descent_parser.rb` | 使える |
| `:racc` | Racc の文法（`grammar/perl_racc.y`）から生成した Ruby | `lib/ppism/racc_parser.rb` | 使える |
| `:lrama` | Lrama の文法（`src/perl_lrama.y`）から生成した C | `src/perl_lrama.c` | 使えない（mrbgem だけ） |

生成し直すときは、リポジトリの直下で `picorake generate:racc` と `picorake generate:lrama`。
