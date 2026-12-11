# picoruby-ppism-r2p

Ruby → Perl の逆変換（`Ppism::RubyToPerl`）を PicoRuby で動かす mrbgem。

```ruby
Ppism::RubyToPerl.convert('puts "Hello" if 1 < 2')   # => Perl のソース
Ppism::RubyToPerl.demo(src)   # "# Perl (ruby_to_perl)" と Perl、"# Output" と Ruby を実行した出力を表示する
```

Ruby の本体は、リポジトリの [`lib/ppism/ruby_to_perl.rb`](../lib/ppism/ruby_to_perl.rb) と `lib/ppism/ruby_to_perl/`。
CRuby と同じファイルを使う。CRuby では prism gem の木を歩き、PicoRuby では [picoruby-prism-ast](../picoruby-prism-ast/README.md) の木を歩く。
PicoRuby には `require` が無いので、`ruby_to_perl.rb` と、それが `require_relative` するファイルを、その順に irep にまとめる。

Perl → Ruby の [picoruby-ppism](../picoruby-ppism/README.md) とは別の gem にしてある。Perl → Ruby だけを使う組み込みに、prism-ast を背負わせないためだ。

## 組み込み方

```ruby
conf.gem core: "mruby-compiler"
conf.gem gemdir: "/path/to/mruby_pl/picoruby-prism-ast"
conf.gem gemdir: "/path/to/mruby_pl/picoruby-ppism-r2p"
```

`Regexp` を使うので、`mruby-regexp`（mruby の stdlib の gembox に入っている）が要る。

## 確かめ方

```sh
picorake test               # test/r2p_mruby_test.rb: デモの Ruby を mruby で変換し、CRuby と同じ Perl になる
picorake r2p:mruby_parity   # r2p のテストが変換する Ruby の断片を全部、mruby でも変換して比べる
```
