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
Ppism.demo(src, :descent)          # 変換後の Ruby と実行結果を表示（iOS の REPL 用）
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

## iPhone で動かす

[R2P2-darwin](https://github.com/bash0C7/R2P2-darwin) の REPL アプリに組み込んでいる。
Ruby / Perl と、パーサ3方式を画面で切り替えられる。

![iOS Simulator で Perl 5.40 の class を動かしたところ](docs/images/ios-repl-perl-modern.png)

記録は `docs/notes/2026-12-ios-baseline.md`。
