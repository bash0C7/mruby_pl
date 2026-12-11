# mruby-prism-ast

PicoRuby（mruby）で `PrismAST.parse` を使えるようにする mrbgem。
mruby-compiler が内部で使っている prism で Ruby のソースを構文解析し、その木を Ruby のオブジェクトに写して返す。
一番上のモジュールは `PrismAST`。その下のクラス名と読み出しは CRuby の prism gem と同じなので、prism の木を歩く Ruby のコードは、
`Prism` をどちらかに向けるだけで CRuby でも mruby でも動く（例: mruby-ppism-r2p の `Ppism::RubyToPerl::Prism`）。

```ruby
r = PrismAST.parse("puts 1 + 2")
r.success?                                  # => true
call = r.value.statements.body[0]           # PrismAST::CallNode
call.name                                   # => :puts
call.arguments.arguments[0].receiver.value  # => 1
call.location.start_line                    # => 1
call.slice                                  # => "puts 1 + 2"
```

## 何がそろっているか

- ノードのクラス: prism のすべてのノード（`PrismAST::CallNode`、`PrismAST::IfNode` …）。`PrismAST::Node` の子クラス。
- フィールドの読み出し: CRuby と同じ名前。位置のフィールド（`if_keyword_loc` など）は `PrismAST::Location` を返す。
  `_loc` を外した名前（`if_keyword`）は、その位置の文字列を返す。
- `type`（`:call_node`）、`child_nodes`、`compact_child_nodes`、`location`、`slice`、フラグの述語（`exclude_end?`、`safe_navigation?` …）。
- `PrismAST::Location`: `start_offset`、`length`、`end_offset`、`start_line`、`end_line`、`start_column`、`slice`。
- `PrismAST::ParseResult`: `value`、`errors`、`warnings`、`success?`、`failure?`。エラーは `message` と `location` を持つ。

`Prism` を名乗らないのは、PicoRuby の picoruby-prism（mruby/c 向け、`class Prism`）と同じビルドに入れてもぶつからないため。

無いもの: コメント、マジックコメント、トークン列（`PrismAST.lex`）、`Visitor`、`node_id`。

## 作り

- ノードのクラス（Ruby）と、木を写す C は、ビルドのときに **mruby-compiler に入っている prism の `config.yml`** から生成する
  （`templates/`。生成先はビルドのディレクトリ）。prism の版が上がっても、作り直せば追従する。
- 木は一度に全部写して、prism の arena はすぐに返す。同じノードを読めば、いつも同じオブジェクトが返る。
- 位置は整数1つ（開始 << 32 | 長さ）で持ち、`Location` は読むときに作る。そのため `MRB_INT64` が要る。
- 64bit を超える整数リテラルは `RangeError` にする（PicoRuby に Bignum が無いため）。

フィールドの名前は prism の版で変わることがある。CRuby 4.0 に付いている prism 1.8 と、mruby-compiler の prism 2.1 では、
たとえば `WhileNode` の `closing_loc` が `end_keyword_loc` に、`SymbolNode` の `value_loc` が `content_loc` になった。
両方で動かすコードは、版で違う名前を `respond_to?` で読み分ける。

## 組み込み方

```ruby
conf.gem core: "mruby-compiler"
conf.gem gemdir: "/path/to/mruby_pl/mruby-prism-ast"
```

## 大きさ

host の mruby で測った値:

- 木: ノード1つにつきオブジェクト約1.5個（ノード自身と、リストの配列、文字列）。40KB の Ruby のソースで、ノードは 7,310 個、オブジェクトは 10,687 個。
- コード: C が約26KB、生成した Ruby の irep が約120KB。
