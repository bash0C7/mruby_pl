# Ruby → Perl の逆変換（設計）

## 目的

ppism は Perl のサブセットを Ruby にして PicoRuby で動かす。その逆向き、Ruby のサブセットを
Perl のソースにする道を足す。Kanagawa.pm #1（2027-02-06）の登壇で
「Perl → Ruby だけでなく Ruby → Perl も」「往復しても同じ出力」を見せるのが狙い。

正しさの基準は1つ。**変換した Perl を `/usr/bin/perl` で動かした出力 == 元の Ruby を動かした出力**。
往復（Perl → Ruby → Perl）は、**元の Perl の出力 == 往復した Perl の出力** で確かめる。

## 範囲

デモで見せられる小さな Ruby。

- 値: 整数、浮動小数点、文字列、シンボル（文字列として）、true / false / nil、配列、ハッシュ、範囲
- 式: 算術（`+ - * / % **`）、比較、`&& || !`、三項演算子、文字列の式展開、多重代入
- 文: 代入（`+=` などを含む）、`if / elsif / else / unless`、後置の `if / unless / while / until`、
  `while / until / loop`、`break / next`、`case / when`
- 繰り返し: `each`、`each_with_index`、`times`、`upto`、`downto`、`step`、範囲の `each`
- メソッド: トップレベルの `def`（既定値つき引数、暗黙の戻り値、再帰）と呼び出し
- 組み込み: `puts`、`print`、`p`（型が分かる値だけ）、文字列・配列・ハッシュの主なメソッド
- 往復: ppism が Perl から出した Ruby（`Ppism::Runtime.*` を呼ぶ Ruby）を Perl に戻す

## 範囲外（いまはやらない）

- クラス、モジュール、`yield` とブロックを受けるメソッド定義、Proc / lambda、例外
- 64bit を超える整数（Ruby は Bignum、Perl は浮動小数点になる）、Rational
- 文字列の破壊的変更が別名に見えること（`t = s; s << "x"` で t も変わる Ruby の挙動）
- 型が1つに決まらない式（下の「型」）。黙って違う Perl を出さず、変換をエラーで止める
- PicoRuby（iOS の REPL）の上での逆変換（次の節）

## どこで動かすか（決めたこと）

**ホストの CRuby だけで動かす。Ruby の構文解析は prism gem（CRuby に付いている）に任せる。**

調べたこと:

- PicoRuby の mruby-compiler は prism を C の内側で使っていて、Ruby から木を取る口はない。
- picoruby の `mrbgems/picoruby-prism` は `Prism.parse(src)` を持つが、mruby/c 向け（`mrbc_*` API）で、
  戻り値は `pm_prettyprint` の文字列。R2P2-darwin の REPL が使う mruby VM には載らず、木も返さない。
- ppism の中の Perl パーサのように、Ruby のサブセットのパーサを手で書くこともできる。

理由:

- 正しさの基準に `/usr/bin/perl` が要る。確かめられる場所はホストだけ。
- 手書きの Ruby パーサは、prism と食い違う2つめの Ruby パーサになる。登壇まで2か月の作業として割に合わない。
- 逆変換の中心は「Ruby の意味を Perl でどう保つか」（型、真偽、配列の参照、ハッシュの順序）で、
  パーサではない。prism の木をそのまま歩けば、そこに時間を使える。

違ったときの代償: iOS の REPL で Ruby → Perl を見せたくなったら、C で prism の木を mruby の Array に
写す口（ppism の `src/` に C がすでにある）か、手書きのパーサが要る。そのとき変換器は
`Prism::Node` の API から Array の木に書き換えることになる（変換の規則はそのまま使える）。

## 置き場所

- `lib/ppism/ruby_to_perl.rb` — 入口 `Ppism::RubyToPerl.convert(src) # => Perl のソース`
- `lib/ppism/ruby_to_perl/*.rb` — 型の推論、Perl の出力、補助の Perl（prelude）
- `tools/r2p.rb` — `ruby tools/r2p.rb prog.rb` で Perl を標準出力に出す
- mrblib には置かない（gem に入れると PicoRuby の上で動かない Ruby が載るため）

## 木の形

**prism の木（`Prism::Node`）をそのまま使い、自前の木は作らない。** 型の推論結果は、ノードを鍵にした
別の表に持つ（ノードに書き込まない）。

決めたこと: 自前の木は、PicoRuby で前段を差し替えるときにだけ効く。PicoRuby で動かさないと決めたので、
いまは作らない。代償は「どこで動かすか」の節と同じ。

## やり方

2つの段で進める。

1. **型の推論**（`Types`）: プログラム全体を見て、ローカル変数・メソッドの引数・戻り値の型を決める。
   メソッドの引数は呼び出し側の実引数の型を合わせ、戻り値は `return` と最後の式の型を合わせる。
   再帰があるので、表が変わらなくなるまで繰り返す（不動点）。
2. **Perl の出力**（`Emitter`）: 型を見て Perl の式を選ぶ。

### 型

`int float str bool nil array(要素) hash(キー, 値) range sym pl` と、それらの和（nil との和が主）。

- `pl` は「Perl の値」。往復のときに `Ppism::Runtime.*` が返す値で、Perl の意味のまま扱えばよい。
- 型で式の形が変わる演算（`+`、`==`、`<`、`/`、表示、真偽）で型が1つに決まらなければ、
  変換をエラーにする（行番号と、決まらなかった型を出す）。

### Perl の出し方の規則

| Ruby | Perl | 理由 |
|---|---|---|
| ローカル変数 `x` | `my $x` | 最初の代入がスコープ直下の文ならそこで `my`。でなければスコープの先頭で `my ($x, ...)` |
| 配列 `[1, 2]` | `[1, 2]`（参照） | Ruby の配列は参照。`b = a; b << 4` で a も変わるのを保つ |
| ハッシュ `{a: 1}` | `rb_hash("a" => 1)`（順序を保つ tie の参照） | Ruby のハッシュは挿入順。Perl の素のハッシュは順序が決まらない |
| `puts "x"` | `print "x\n";` | 末尾が改行でないと分かる文字列と数だけ。分からないものは `rb_puts(...)` |
| `a + b`（文字列） | `$a . $b` | 型で選ぶ |
| `a == b`（文字列） | `$a eq $b` | 型で選ぶ |
| `a / b`（整数どうし） | `rb_idiv($a, $b)` | Ruby の整数の割り算は負の方へ切り捨て。`use integer` で割ってから向きを直すので 64bit で正確 |
| 浮動小数点の表示 | `rb_fstr($x)` | Ruby は `7.0`、`0.30000000000000004`、`1.0e+20`。Perl は `7`、`0.3`、`1e+20` |
| `true` / `false` の表示 | `($x ? "true" : "false")` | Perl の真偽値は 1 と "" |
| `if x`（x が整数や文字列） | `if (defined $x)` か、条件なし | Ruby で偽は nil と false だけ。0 も "" も真 |
| `x \|\| y`（x が nil になりうる整数など） | `$x // $y` | 同上 |
| `arr.each do \|x\|` | `for my $x (@$arr) {` | `next` / `break`（→ `last`）がそのまま効く |
| `n.times do \|i\|` | `for my $i (0 .. $n - 1) {` | |
| `arr.map { \|x\| x * 2 }` | `[map { $_ * 2 } @$arr]` | 本体が式1つで入れ子のブロックがないときは `$_` に置き換える。でなければ `my $x = $_;` |
| `def f(a, b = 2)` | `sub f { my ($a, $b) = @_; $b = 2 if @_ < 2; ... }` | |
| 最後の式 | `return 式;` | `if` が最後なら各枝に押し込む。戻り値が nil のメソッドには付けない |
| `even?` / `sort!` | `even_p` / `sort_bang` | Perl の名前に `?` `!` は使えない |
| 補助の sub | ファイルの末尾に、使ったものだけ | 読む人の目を本体に向けるため。どれも sub と package だけで、実行時の文を持たない |

ソースに ASCII でない文字があるときだけ、先頭に `use utf8;` と `binmode(STDOUT, ":encoding(UTF-8)");` を出す
（`length` が文字数を数えるように）。

### 往復（Perl → Ruby → Perl）

ppism が出す Ruby は、Perl の意味を `Ppism::Runtime.*` の呼び出しに込めている。逆変換はその語彙を
Perl の演算に戻す（`Runtime.print(a, b)` → `print a, b`、`Runtime.add(a, b)` → `$a + $b`、
`Runtime.str_eq` → `eq`、`Runtime.truthy?(x)` → `x`）。戻り値の型は `pl`。
ppism が素の Ruby で出した式（`n < 2`、`i += 1`、`a_ary.size`）は、ppism が整数と推論したところなので、
Ruby の意味の規則で出せば Perl でも同じになる。

`def f(*_args)` → `sub f { my @_args = @_; ... }` ではなく、`_args.shift` → `shift`、`a, b = _args` → `my ($a, $b) = @_` のように
`@_` に戻す。Perl のソースの見た目まで元に戻すこと（`a_ary` → `@a`）は狙わない（出力が同じなら合格）。

## テストの基準

- `test/r2p_*_test.rb`（minitest、CRuby）。`picorake test` の `test/run_all.rb` がまとめて拾う。
- `assert_same_as_ruby(src)`: `ruby` で src を動かした出力と、変換した Perl を `/usr/bin/perl` で動かした出力が
  同じ。perl が stderr に何か出したら（`use warnings` の警告を含む）失敗。
- `test/r2p/fixtures/*.rb`: デモに使う Ruby。上と同じ基準で全部を突き合わせる。
- 往復: `test/fixtures/*.pl` を ppism で Ruby にし、逆変換した Perl の出力が元の Perl の出力と同じ。
  通らないものは、理由を書いた除外の一覧に載せる（黙って飛ばさない）。
- 出力の形（読みやすさ）を固めたい所だけ、変換結果の文字列を比べるテストを置く（`puts "hi"` → `print "hi\n";` など）。
- 範囲外の構文は `Ppism::RubyToPerl::Unsupported`（行番号つき）になることをテストする。

## 決めたことの一覧

1. ホストの CRuby だけで動かす（上の節）。
2. prism の木をそのまま使う（上の節）。
3. 配列とハッシュは参照で持つ。代償: Perl らしい `@a` の見た目にならない。往復の見た目も `@a` に戻らない。
4. ハッシュは順序を保つ tie（補助の package `RbHash`）。代償: 変換後の Perl に補助が増え、遅い。デモの規模では問題にならない。
5. 型が決まらなければエラーで止める。代償: 受け付ける Ruby が狭くなる。違う出力を黙って出すよりよい。
6. 整数の割り算は補助の `rb_idiv`（当初は `POSIX::floor` の予定だったが、2**53 を超えると精度が落ちるのでやめた）。代償: 変換後の Perl に補助が1つ増える。
7. 文字列はバイトのまま扱い、ASCII でない文字があるときだけ `use utf8` する。
8. nil の扱い（実装しながら決めた）:
   - ハッシュと配列の添字の読み出し（`h[k]`、`a[i]`）は nil になりうる型にする。`first / last / pop / shift` は nil を混ぜない。
     代償: 空の配列の `first` が nil になる Ruby とは、表示の所でずれうる。
   - 算術の被演算子と、メソッドの受け手からは nil を外す。Ruby でもそこが nil なら例外で止まるので、動く Ruby では nil ではないため。
     代償: Ruby なら例外になる所で、Perl は警告を出して先に進む。
   - nil になりうる整数・文字列の表示は `$x // ""`。
9. `sort` / `reduce` は、プログラムに a / b という名前の変数があるときだけ `$::a` / `$::b` と書く（`my $a` に隠されないように）。
10. `Float#round(桁数)` はエラーにする。Ruby の丸めは `sprintf` と違い（2.675.round(2) が 2.68）、合わせきれないため。
11. 条件の中の `&&` / `||` は両辺を条件として出す。値として使う `&&` は、左が真偽値のときだけ受け付ける。
12. 往復の Ruby の `def f(*_args)` は、Perl の sub の呼び出し規約のまま戻す（`_args` → `@_`、配列は `return @$x` でリストのまま返す）。
    `Runtime.scalar_of(f())` は `scalar(f())` にする。Perl が文脈で決める値（リストの最後か個数か）を、Perl 自身に決めさせるため。

## 追記: PicoRuby でも動くようにした（#3）

上の「どこで動かすか」では、ホストの CRuby だけで動かすと決めた。その後 #3 で、mruby-compiler の prism の木を
Ruby に渡す gem（picoruby-prism-ast）を足したので、同じ Ruby のコードが PicoRuby でも動く（picoruby-ppism-r2p）。
計画と確かめ方は [2026-12-11-prism-ast-on-mruby.md](2026-12-11-prism-ast-on-mruby.md)。

## 追記: 例外・ブロックを受けるメソッド・クラス（feat/r2p-scope）

上の「範囲外」にあったクラス、`yield` とブロックを受けるメソッド定義、例外を範囲に入れた。デモで
「普段書く Ruby」を見せるため。基準は変わらない（Perl の出力 == Ruby の出力、stderr は空）。

### 増えた範囲

- 例外: `raise "msg"` / `raise Klass` / `raise Klass, "msg"` / `raise Klass.new(...)` / `raise e` / 中身なしの `raise`（rescue の中）、
  `begin / rescue（複数の節、複数のクラス、=> e）/ else / ensure / end`、メソッド全体の `rescue / ensure`、`retry`、
  `x rescue y`、`e.message` / `e.class` / `e.is_a?`、`class FooError < StandardError` の独自例外（`initialize` と `super(msg)` も）。
  組み込みの例外は StandardError / RuntimeError / ArgumentError / TypeError / ZeroDivisionError / IndexError / KeyError / RangeError / NameError。
- ブロックを受けるメソッド: `yield`（値も使える）、`block_given?`、`&block` 引数と `block.call`、`foo(&block)` での受け渡し、
  `list.each(&block)`、ブロックの中の `next 値`。トップレベルの `def` でもクラスのメソッドでもよい。
- クラス: `attr_reader / attr_writer / attr_accessor`、`initialize`、インスタンス変数、インスタンスメソッド（括弧ありなし、`self`、
  `?` で終わる名前、`==` `+` `*` `<=>` などの演算子）、`def self.foo` のクラスメソッド、単一継承と `super` / `super(...)`、
  `obj.attr += 1`、`self.class`、`private`（引数なし）。

### Perl の出し方の規則（追加）

13. クラスは `package Klass { ... }`、オブジェクトは `bless {}, $class` したハッシュリファレンスで、インスタンス変数 `@x` は `$self->{x}`。
    親のないクラスに `new` を出し（`initialize` を呼ぶ）、子は `use parent -norequire` でそれを継ぐ。メソッドの呼び出しは Perl の動的ディスパッチに任せる。
14. メソッド名は、演算子を英語の名前に（`==` → `equals`、`+` → `plus`）、`x=` を `set_x` に、Perl の組み込み関数と同じ名前は `_` を足す（トップレベルの `def` と同じ規則）。
15. 型にはオブジェクト `[:obj, クラス名]` を足した。メソッド呼び出しの型は、継承した定義と子クラスの上書きの全部を合わせる。インスタンス変数の型は継承の根のクラスごと。
16. 例外は `die Klass->new(...)` と `eval { ...; 1 }`。Perl 自身の文字列のエラー（`rb_idiv` の `ZeroDivisionError: ...`、剰余の 0）は `rb_error` で例外オブジェクトにする。
    eval の中から `return` / `next` / `break` で抜けると Perl では eval しか抜けないので、eval の中に来るものは Unsupported。
    `ensure` は全体を eval で包み、ensure の部分を走らせてからエラーを投げ直す。`retry` はラベルつきの裸のブロックと `redo`。
17. `rescue => e` の e は、何も起きなければ nil のまま読まれるので型に nil を足し、各節の中ではその節のクラスに絞る（同じ e を節ごとに使い回すのが普通の書き方なので）。
18. ブロックはコード参照 `sub { my (...) = @_; ... }` にして最後の引数で渡し、ブロックを取るメソッドには渡さないときも `undef` を渡す。
    sub の側は先に `my $block = pop;` で取る。既定値つき引数の `@_ < N` の判定を崩さないため。ブロックの中の `next v` は `return v`。

### 範囲外のまま（Unsupported で止める）

- モジュール、`include`、クラス変数 `@@x`、クラスの中の定数、クラスの再オープン、入れ子のクラス、`A::B`、Struct、`method_missing`、`respond_to?`
- 可変長引数・キーワード引数（クラスのメソッドでも）、Proc / lambda / `->`、ブロックの中の `break` と `return`
- オブジェクトの `include?` / `sort` / ハッシュのキー（Perl だと参照の比較や文字列になる）、`==` を定義していないオブジェクトの `==`
- `to_s` / `inspect` を定義していないオブジェクトの表示（Ruby はアドレスを出す）、String を返さない `to_s`
- `class` 文より前のトップレベルでのクラスの参照（Ruby は NameError、Perl の package は最初からある）
- 捕まえなかった例外: Perl も die するが、終了コードは Ruby の 1 と違い 255、メッセージは `msg (Klass)` だけ
