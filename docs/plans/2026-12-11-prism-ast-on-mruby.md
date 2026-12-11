# PicoRuby の上で prism の木を Ruby に渡す（#3、案1）

## 目的

Ruby → Perl の逆変換（`Ppism::RubyToPerl`）を、ホストの CRuby だけでなく PicoRuby（iOS の REPL）でも動かす。
足りないのは「Ruby のソースから構文木を取り出して Ruby の側に渡す口」だけなので、それを mrbgem として足す。

正しさの基準: **同じ Ruby のソースに対して、mruby 上の `RubyToPerl.convert` が CRuby 上と同じ Perl を出す。**

## 決めたこと

1. **gem `picoruby-prism-ast` を足す。** `Prism.parse(src)` が CRuby の prism gem と同じ形の木を返す。
   - クラス名（`Prism::CallNode` など）、フィールドの読み出し（`receiver`、`name`、`body` …）、
     `type`、`compact_child_nodes`、`location`（`start_line`、`slice`）、`slice`、フラグの述語（`exclude_end?` など）、
     `ParseResult#value / errors / success?` をそろえる。逆変換のコードは手を入れずにそのまま使える。
2. **変換のコードは、ビルドのときに prism の `config.yml` から生成する。**
   mruby-compiler に入っている prism と同じ `config.yml` を読むので、prism の版が上がっても追従する（issue の「版の追従」）。
   生成するのは2つ。木を mruby の値に写す C と、ノードのクラスを定義する Ruby（mrblib）。
3. **木は一度に全部写す。** 遅延で包む方式は、同じノードに別のオブジェクトが返り、
   逆変換の型推論（ノードをキーにしたハッシュ）が壊れるので取らない。
4. **位置は整数1つ（開始 << 32 | 長さ）で持つ。** `Location` は読むときに作る。ノードの数だけ `Location` を作らないため。
5. **逆変換の Ruby は、もう1つの gem `picoruby-ppism-r2p` で mruby に載せる。**
   picoruby-ppism と同じく、`lib/ppism/ruby_to_perl.rb` の `require_relative` の行を読んでファイルを並べる。
   Perl → Ruby だけ使う人に prism-ast を背負わせないため、picoruby-ppism には混ぜない。

## 手順

1. host の mruby に `picoruby-prism-ast` を足し、`Prism.parse` の木をテストで確かめる（TDD）。
2. 同じダンプ（型、名前、値、位置）を CRuby と mruby で取り、r2p のフィクスチャで一致を確かめる。
3. `picoruby-ppism-r2p` を足し、フィクスチャの変換結果が CRuby と一致することを確かめる。
4. メモリの量を測る（ノードの数、オブジェクトの数、生成した irep の大きさ）。
5. R2P2-darwin の iOS ビルドで smoke する（別 PR）。

## 範囲外

- コメント、マジックコメント、トークン列（`Prism.lex`）。逆変換は使わない。
- 64bit を超える整数リテラル。PicoRuby に Bignum がないので RangeError にする。
