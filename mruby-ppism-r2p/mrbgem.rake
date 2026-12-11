MRuby::Gem::Specification.new('mruby-ppism-r2p') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Ruby -> Perl for PicoRuby: Ppism::RubyToPerl over mruby-prism-ast'
  spec.add_dependency 'mruby-prism-ast'
  # demo runs the Perl back through ppism (Ppism.capture) for the round trip.
  spec.add_dependency 'mruby-ppism'

  # The Ruby is ../lib/ppism/ruby_to_perl.rb, shared with the rubygem.
  # PicoRuby has no require, so the files are that one and then the ones it
  # requires, in its order, as CRuby loads them.
  lib = File.expand_path('../lib/ppism', __dir__)
  entry = File.join(lib, 'ruby_to_perl.rb')
  parts = File.read(entry).scan(/^\s*require_relative "(ruby_to_perl\/\w+)"/).flatten
  spec.rbfiles = [entry] + parts.map { |n| File.join(lib, "#{n}.rb") }
end
