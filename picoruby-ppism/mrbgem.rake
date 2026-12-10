MRuby::Gem::Specification.new('picoruby-ppism') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Perl subset front end for PicoRuby: Perl -> Ruby source -> prism -> irep'
  # The Racc runtime (30_racc_runtime.rb) ends a parse with catch/throw.
  spec.add_dependency 'mruby-catch'
end
