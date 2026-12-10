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

- クラスが定義されていれば、その方式は使える（`Ppism.available_parsers`）。`00_ppism.rb` を変更する必要はない。
- 構文エラーは `Ppism::ParseError.new(message, line)` を raise する。`Ppism.parse` がこれを捕まえて `ParseResult#errors` に入れる。

## 共有するもの（各方式で作り直さない）

- **トークン列**: `Ppism::Lexer`（`10_lexer.rb`）。トークンは `[type, value, line]`。type は `:num :str :dstr :scalar :array :hash :arylen :qw :ident :op :eof`。`and or not x eq lt ...` のような単語の演算子は `:ident` で来る。
- **文字列の展開**: `:dstr` トークンの値は、`Ppism::Interpolation.parse(raw, line)` に渡して木にする。
- **`my` の2つの形**: 括弧つきの `my ($a, $b)` / `my ($x)` は `[:mylist, [vars], line]`、括弧なしの `my $x` は `[:my, [var], line]`。Perl ではリスト代入とスカラー代入で意味が違うため（`my ($x) = @_` は最初の要素、`my $x = @a` は要素数）。
- **木の形**: `test/descent_expr_test.rb` と `test/descent_stmt_test.rb` が、木の形を実行できる仕様として示している。迷ったら `Ppism.parse(src).value`（`:descent`）の出力が正解。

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
