# パーサ方式の約束事（3方式共通）

ppism はパーサを3方式持つ。`:descent`（手書きの再帰下降）、`:racc`（Racc 生成）、`:lrama`（Lrama 生成）。
どの方式も同じ入力から**同じ木**を返す。この文書は、方式を足す人が守る約束をまとめたもの。

## 入口

```ruby
Ppism.parse(src, parser: :racc)  # => Ppism::ParseResult
```

`Ppism.parse` は `Ppism.lex(src)` でトークン列を作り、方式のクラスに渡す。

```ruby
Ppism::RaccParser.new(tokens).parse   # => 木（[:block, [stmt...], 1]）
Ppism::LramaParser.new(tokens).parse  # 同上（C で定義）
```

- クラスが定義されていれば、その方式は使える（`Ppism.available_parsers`）。`lib/ppism.rb` を変更する必要はない。
- 構文エラーは `Ppism::ParseError.new(message, line)` を raise する。`Ppism.parse` がこれを捕まえて `ParseResult#errors` に入れる。

## 共有するもの（各方式で作り直さない）

- **トークン列**: `Ppism::Lexer`（`lib/ppism/lexer.rb`）。トークンは `[type, value, line]`。type は `:num :str :dstr :scalar :array :hash :arylen :qw :ident :op :eof`。`and or not x eq lt ...` のような単語の演算子は `:ident` で来る。
- **文字列の展開**: `:dstr` トークンの値は、`Ppism::Interpolation.parse(raw, line)` に渡して木にする。
- **`my` の2つの形**: 括弧つきの `my ($a, $b)` / `my ($x)` は `[:mylist, [vars], line]`、括弧なしの `my $x` は `[:my, [var], line]`。Perl ではリスト代入とスカラー代入で意味が違うため（`my ($x) = @_` は最初の要素、`my $x = @a` は要素数）。
- **木の形**: ノードは `[kind, フィールド..., 行番号]` の配列。種類ごとのフィールドの名前と数は `lib/ppism/node.rb` の `Ppism::Node::FIELDS`（末尾を省ける種類は `OPTIONAL`）。`test/node_shape_test.rb` が、3方式の木がこの表どおりであることと、表の種類がすべて実際に出てくることを確かめる。種類やフィールドを足すときは、表も足す。
  `test/descent_expr_test.rb` と `test/descent_stmt_test.rb` は、入力ごとの木の形を実行できる仕様として示している。迷ったら `Ppism.parse(src).value`（`:descent`）の出力が正解。

## 正解の確かめ方

- `test/parity/corpus.rb` の `PARITY_SOURCES` と `test/fixtures/*.pl` で、`:descent` と同じ木になること。`PARITY_ERRORS` はどの方式でも拒否されること（エラーの行は違ってよい）。
- CRuby に載る方式（`:racc`）は `test/parity_test.rb`、mruby にだけ載る方式（`:lrama`）は `test/mruby/parity.rb` が確かめる。どちらも `picorake test` で回る（picorake は https://github.com/bash0C7/picorake ）。
- 手書きパーサの振る舞いを変えたくなったら、方式の側で合わせずに理由を書いて相談する。

## 手書きパーサの決めごと（文法を書くときに効くもの）

- 括弧つきの式は、空・カンマを含む・範囲のときだけ `[:list, ...]`。それ以外はただのグループ化（`(1+2)*3`）。
- `foreach` / 後置 `for` のリストが範囲そのものなら `[:list, [range], line]` で包む。
- `unless c` は `[:if, [[[:not, c, l], block]], else, l]`、`until c` は `[:while, [:not, c, l], block, l]`。後置の `if` / `unless` / `while` / `until` / `for` も同じ形のノードにし、本体は `[:block, [stmt], l]`。
- 括弧なしの呼び出し: `NAMED_UNARY`（`shift pop scalar defined length lc uc int abs sqrt chr ord keys values exists delete reverse sort`）は引数を高々1つ、加減算の優先順位で取る。それ以外の単語はリスト演算子として、文の終わりまでのカンマ区切りを引数にする。
- `use` / `no` の文は木に残さない。
- 行番号は各ノードの最後の要素。原則はそのノードの最初のトークンの行だが、手書きパーサの実際は次のとおりで、こちらが正解: 二項演算子（`+` や `eq` など）は演算子の行、`**` は底の先頭行、`or` / `and` / `xor` は右辺の先頭行、括弧の式は `(` の行。

## M2 で増えた木（coverage を上げるために足したもの）

`test/descent_more_test.rb` が形の仕様。迷ったら `Ppism.parse(src).value`（`:descent`）が正解。

- **トークン**: `:match [pat, flags]`、`:subst [pat, repl, flags]`、`:trans [from, to, flags]`、`:qr [pat, flags]`、`:readline "STDIN"|"$fh"` が増えた。`$` `@` `%` `$#` `&` は前置のとき演算子トークン（デリファレンスと `&foo`）。`->` の直後の `@*` `%*` `$*` は1つの演算子トークン。`Foo::bar` は1つの `:ident`。数値・ヒアドキュメント・q/qq・POD は字句解析器が片付けるので、文法は気にしなくてよい。
- **共有の補助**: `:match` / `:qr` / `:subst` のパターンは `Interpolation.parse(raw, line, regex: true)`、`:subst` の置換は `e` フラグなら `[:code, Interpolation.parse_code(repl, line), line]`、それ以外は `Interpolation.parse(repl, line)`。`:trans` は生の文字列のまま `[:trans, from, to, flags, line]`。
- **ハッシュ**: `%h` → `[:hv, "h", l]`、`$h{k}` → `[:helem, "h", key, l]`（`{word}` と `{-word}` は `[:str]`）、`@a[...]` → `[:slice, "a", list, l]`、`@h{...}` → `[:hslice, "h", list, l]`（添字は常に `[:list, ...]`）、`(LIST)[...]` → `[:lslice, list, list, l]`。`word =>` の word は `[:str]`。
- **リファレンス**: `[...]` → `[:anon_array, items, l]`、式の位置の `{...}` → `[:anon_hash, items, l]`、`\X` → `[:ref, X, l]`（`\&f` は `[:ref, [:funcref, "f", l], l]`）、`@$r` `@{...}` `$r->@*` → `[:deref, "@", inner, l]`（`%` `$` `$#` も同じ）、`$$r[0]` → `[:index, r, 0, l]`。
- **添字の連鎖**: `->[i]` → `[:index, base, i, l]`、`->{k}` → `[:hindex, base, key, l]`、`->(args)` → `[:call_ref, base, args, l]`、`->name(args)` → `[:method, base, "name", args, l]`。添字（`:elem :helem :index :hindex`）の直後の `[` `{` は矢印を省いた添字。`Word->` の Word は `[:str]`（組み込みの語を除く）。
- **呼び出し**: `&name(...)` → `[:call, "name", args, l]`、`&$f(...)` / `&{$f}(...)` → `[:call_ref, f, args, l]`。`map/grep/sort/first/any/all/none/reduce BLOCK LIST` は第1引数が `[:block_fn, block, l]`。`map/grep EXPR, LIST` も EXPR を `[:block_fn, [:block, [EXPR], l], l]` に包む。`sort NAME LIST` は `[:funcref, "NAME", l]`。`print/say/printf` のファイルハンドルは第1引数 `[:fh, "STDERR"|expr, l]`。
- **ブロック**: 文頭の `{` は `[:bare_block, block, l]`、`do {}` → `[:do_block, block, l]`、`do {} while/until c` → `[:do_while, block, cond, l]`（until は `:not`）、`eval {}` → `[:eval_block, block, l]`、`sub {}` → `[:anon_sub, block, l]`、`try {} catch ($e) {}` → `[:try, block, [:sv, "e", l], block, l]`。
- **文**: `LABEL:` → `[:label, "LABEL", stmt, l]`、`next/last/redo LABEL` → `[:next, "LABEL", l]`、`...` → `[:yada, l]`、`package Foo;` → `[:package, "Foo", l]`、`use parent ...` → `[:use_parent, [names], l]`、`__PACKAGE__` → `[:package_name, l]`。
- **宣言**: `our` / `state` / `local` は `[:our, vars, l]` などで、括弧の有無で形は変わらない（`my` だけが `:my` / `:mylist` に分かれる）。`local` の中身は左辺値の式。`foreach my ($k, $v) (...)` の変数は `[:mylist, ...]`。
- **シグネチャ**: `sub f ($x, $y = 2) {...}` は本体の先頭に `my ($x, $y) = @_;` と `if (@_ < 2) { $y = 2 }` を足した `[:sub, ...]` にする（専用のノードはない）。プロトタイプ `($$)` は捨てる。
- **演算子**: `=~` / `!~` → `[:bind, op, target, rhs, l]`。`//` → `[:or_d, a, b, l]`（`||` と同じ段）。`| ^`（`&&` の下）、`&`（その下）、`<< >>`（`+` の上の段）、単項 `~` は `[:unop, "~", x, l]`。`isa` は関係演算子の段で、右の単語は `[:str]`。`...` は `..` と同じ `[:range]`。代入演算子に `//= x= |= &= ^= <<= >>=`。`(X) x N` の `(X)` は1要素でも `[:list]`。
- **名前つき単項演算子**: 一覧は `DescentParser::NAMED_UNARY`。引数は shift の段（`<<` `>>`）で取る。`reverse` と `sort` はリスト演算子に移った。
- **ファイルテスト**: `-e` `-f` `-d` `-s` `-z` `-r` `-w` `-x` `-l` は、Lexer が値の後ろでないところで `[:ident, "-e"]` にし、名前つき単項演算子として `[:call, "-e", [引数], line]` になる（引数なしは `$_`）。Lrama は C の `NAMED_UNARY` に同じ名前を持つ。`$a -e` は引き算、`-e =>` は文字列のまま。
## M2 第2弾（5.36〜5.42 の機能）

`test/descent_more_test.rb` の `DescentModernTest` が形の仕様。

- **字句**: `^^` は演算子トークン。`__END__` / `__DATA__` でトークン列は終わり、残りは `Lexer#data`（文法は気にしなくてよい）。
- `defer { }` → `[:defer, block, l]`（文）。
- `$a ^^ $b` → `[:binop, "^^", a, b, l]`（`||` `//` と同じ段）。
- `my sub f {}` / `state sub` / `our sub` → ただの `[:sub, "f", block, l]`。
- `sort NAME LIST` の NAME は、組み込みの語でなく、直後が `->` でも `,` でもなければ `[:funcref]`。`sort byn (3, 1)` の引数は平らに `[funcref, 3, 1]`。
- リスト演算子の語の直後が `,` なら引数なしの呼び出し: `print true, "|"` → `[:call, "true", [], l]`。
- `print P->new` の P は大文字でもファイルハンドルではない（直後が `->` `;` `(` `,` のときは対象外）。
- `$r->@[...]` → `[:aslice_ref, r, list, l]`、`$r->@{...}` → `[:hslice_ref, r, list, l]`、`%h{...}` → `[:kvslice, "h", list, l]`、`%a[...]` → `[:kvslice_index, "a", list, l]`。
- `__SUB__` → `[:call, "__SUB__", [], l]`（`->` の前でもクラス名にしない）。
- `class NAME { ... }` → `[:class, "NAME", block, l]`。文の形 `class NAME;` は次の `class` / `package` か終わりまでを block にする。`:isa(P)` は block の先頭に `[:use_parent, ["P"], l]`。中身: `field $x :a :b = expr;` → `[:field, [:sv, "x", l], ["a", "b"], expr_or_nil, l]`、`method m {...}` → `[:method_def, "m", block, l]`（シグネチャは sub と同じ展開）、`ADJUST {...}` → `[:adjust, block, l]`。
- `=` の右などの項の位置の `not` も `[:not, expr, l]`（expr は代入の段まで）。`map;` / `grep;` のように関数も式もないものは構文エラー。`@{name}` `%{name}` `$#{name}` は `[:av]` `[:hv]` `[:arylen]`（`${name}` が `[:sv]` なのと同じ）。

## プラグマ

- `use integer;` → `[:pragma, "integer", true, l]`、`no integer;` → `[:pragma, "integer", false, l]`（文）。そのほかの `use` / `no` は、これまでどおり何も残さない（`use parent` / `use base` は `[:use_parent]`）。効く範囲（その block の終わりまで）は Resolver が決める。
- `for our $x (...)` → `[:foreach, [:our, [[:sv, "x", l]], l], list, block, l]`（`my` と `state` は `[:my, ...]` のまま）。
