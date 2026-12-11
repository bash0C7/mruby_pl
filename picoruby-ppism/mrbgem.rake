MRuby::Gem::Specification.new('picoruby-ppism') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Perl front end for PicoRuby: Perl -> Ruby source -> prism -> irep'
  # The Racc runtime (racc_runtime.rb) ends a parse with catch/throw.
  spec.add_dependency 'mruby-catch'

  # The Ruby half lives in ../lib/ppism, shared with the rubygem; this gem
  # adds the Lrama parser (src/, C) on top. Listed in files.txt because mruby
  # would otherwise take mrblib/*.rb in name order.
  lib = File.expand_path('../lib/ppism', __dir__)
  spec.rbfiles = File.readlines(File.join(lib, 'files.txt'), chomp: true).map { |n| File.join(lib, "#{n}.rb") }
end
