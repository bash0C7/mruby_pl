MRuby::Gem::Specification.new('picoruby-ppism') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Perl front end for PicoRuby: Perl -> Ruby source -> prism -> irep'
  # The Racc runtime (racc_runtime.rb) ends a parse with catch/throw.
  spec.add_dependency 'mruby-catch'

  # The Ruby half is ../lib, shared with the rubygem; this gem adds the Lrama
  # parser (src/, C) on top. PicoRuby has no require, so the files are the
  # ones lib/ppism.rb requires, in its order, and then lib/ppism.rb itself.
  lib = File.expand_path('../lib', __dir__)
  entry = File.join(lib, 'ppism.rb')
  parts = File.read(entry).scan(/^\s*require_relative "(ppism\/[\w\/]+)"/).flatten
  spec.rbfiles = parts.map { |n| File.join(lib, "#{n}.rb") } + [entry]
end
