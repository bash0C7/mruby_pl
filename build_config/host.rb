# Host mruby (the one vendored in picoruby) with picoruby-ppism, to check
# that the generated Ruby runs on the mruby VM and not only on CRuby.
# Same gems as mruby's default gembox minus mruby-bigint (and the Rational /
# Complex that come with it): picoruby builds have no bigint, so an Integer
# past 64 bits raises RangeError there, and these tests must see that too.
MRuby::Build.new do |conf|
  conf.toolchain
  conf.gembox 'stdlib'
  conf.gembox 'stdlib-ext'
  conf.gembox 'stdlib-io'
  conf.gembox 'metaprog'
  conf.gem core: 'mruby-math'
  # exit: the runners in test/mruby end with the program's status.
  conf.gem core: 'mruby-exit'
  conf.gem core: 'mruby-bin-mruby'
  conf.gem core: 'mruby-bin-mrbc'
  conf.gem File.expand_path('../picoruby-ppism', __dir__)
  conf.gem File.expand_path('../picoruby-prism-ast', __dir__)
  conf.gem File.expand_path('../picoruby-ppism-r2p', __dir__)
end
