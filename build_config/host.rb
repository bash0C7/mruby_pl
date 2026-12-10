# Host mruby (the one vendored in picoruby) with picoruby-ppism, to check
# that the generated Ruby runs on the mruby VM and not only on CRuby.
MRuby::Build.new do |conf|
  conf.toolchain
  conf.gembox 'default'
  conf.gem File.expand_path('../picoruby-ppism', __dir__)
end
