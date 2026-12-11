# Ruby → Perl の逆変換（実装計画）

設計は `2026-12-11-ruby-to-perl-design.md`。ブランチは `feat/ruby-to-perl`、draft PR を main に向けて開く。

各タスクは TDD で進める: テストを書く → 落ちるのを見る → 通す → `picorake test` → commit → push → PR のチェックリストを更新。
確かめ方の基本は `bundle exec ruby -Itest test/r2p_test.rb`（速い）、区切りで `picorake test`（全部）。

## 現在地

- 最終更新: 2026-12-11
- 終わったタスク: T0〜T11（全部）。r2p のテストは 76 本ほど、`picorake test` は全部通る。
- 次にやるとよいこと（計画の外）:
  - Ruby → Perl → Ruby（変換した Perl を ppism で Ruby に戻す）の往復。補助の tie や sprintf を ppism が受け付けるかは未確認。
  - `sort_by` をハッシュに、`&:sym`、正規表現（Ruby と Perl でほぼ同じ書き方の範囲）。
- 続きを始めるには: worktree（`~/ghq/github.com/bash0C7/wt/mruby_pl-ruby-to-perl`）で `bundle install`
  （`vendor/bundle` に入る）→ `picorake test`。別の Mac なら `git fetch && git switch feat/ruby-to-perl`。
  速く回すなら `bundle exec ruby -Itest -e 'Dir["test/r2p_*_test.rb"].each { |f| require "./#{f}" }'`。

## タスク

### T1 骨組みと `puts` / `print`
- テスト: `puts "hi"` / `puts 42` / `print "a", "b"` が ruby と同じ出力。`puts "hi"` の変換結果が `print "hi\n";`。
  範囲外の構文（`class`）が `Unsupported` で行番号つき。
- 作るもの: `lib/ppism/ruby_to_perl.rb`（`convert`）、`tools/r2p.rb`、テストの補助 `assert_same_as_ruby`。

### T2 変数・算術・式展開・型の土台
- テスト: 整数・浮動小数点の四則と `% **`、整数の割り算（負を含む）、`+=`、文字列の `+ * <<`、
  式展開（`"#{x}"`、浮動小数点や真偽を含む）、浮動小数点の表示（`7.0`、`0.1 + 0.2`、`1e20`、`1.5e-5`）、
  多重代入とスワップ、`my` の置き場所（if の中で最初に代入した変数を if の後で使う）。
  型が決まらない式（`x = 1; x = "a"; puts x + 1`）がエラーになる。
- 作るもの: `Types`（ローカル変数の型の表）、`Emitter` の式、補助 `rb_fstr`。

### T3 条件と繰り返し
- テスト: 比較（数と文字列）、`&& || !`、三項、`if/elsif/else/unless`、後置 `if/unless/while/until`、
  `while/until/loop`、`break/next`、Ruby の真偽（`0` と `""` は真、`nil` と `false` は偽）、`x || 5`（x が nil になりうる）、
  `case/when`（整数、文字列、範囲、カンマ区切り、else）。

### T4 メソッド
- テスト: 引数と戻り値、暗黙の戻り値（最後が式、if、nil）、`return` の途中脱出、再帰（fib、fact）、
  既定値つき引数、`?` で終わる名前、引数の型が呼び出し側から決まること、呼ばれないメソッド。
- 作るもの: `Types` の不動点（メソッドの引数と戻り値）。

### T5 配列
- テスト: 参照の共有（`b = a; b << 4`）、`[] []=`、負の添字、`size length empty? first last push << pop shift unshift`、
  `join include? sum min max sort reverse dup +`、`each each_with_index map select reject`、
  `puts arr`（要素ごとに行）、`p arr`、式展開の中の配列（`inspect` の形）。

### T6 範囲と回数の繰り返し
- テスト: `(1..5).each`、`(1...5)`、`n.times`、`1.upto(n)`、`n.downto(1)`、`1.step(10, 3)`、`(1..n).to_a`、
  `(1..n).map / select / sum`。

### T7 ハッシュ
- テスト: 挿入順の `each / keys / values`、`[] []=`、`key? include? delete size empty?`、`Hash.new(0)` で数える、
  シンボルのキー、`puts h` / `p h`（inspect の形）、`h.each_with_index` は範囲外のエラー。
- 作るもの: 補助 package `RbHash`（tie）と `rb_hash`。

### T8 文字列と数のメソッド
- テスト: `length upcase downcase capitalize reverse include? start_with? end_with? strip split chars to_i to_s to_f`、
  `Integer#to_s / even? odd? abs`、`Float#round / floor / ceil`、`format` / `printf`（`%d %s %.2f %5d`）。

### T9 デモの fixture
- テスト: `test/r2p/fixtures/*.rb`（hello、fizzbuzz、fib、単語を数える、素数、配列とハッシュ）を全部 ruby と突き合わせる。
- 作るもの: `picorake r2p RB=prog.rb`（Perl を出す）と `picorake r2p:check RB=prog.rb`（ruby と perl の出力を並べる）。

### T10 往復（Perl → Ruby → Perl）
- テスト: `test/fixtures/*.pl` を `Ppism.to_ruby` してから逆変換し、perl の出力が元と同じ。除外は理由つきの一覧に載せる。
- 作るもの: `Ppism::Runtime.*` の語彙の表、`def f(*_args)` と `_args` の戻し方、グローバル変数。

### T11 文書
- README に「Ruby → Perl」の節（使い方、往復のデモ、範囲）。設計の文書の「決めたこと」を実装に合わせて直す。
