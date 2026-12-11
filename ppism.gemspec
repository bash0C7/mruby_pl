Gem::Specification.new do |spec|
  spec.name     = "ppism"
  spec.version  = "0.1.0"
  spec.authors  = ["bash0C7"]
  spec.license  = "MIT"
  spec.summary  = "Perl on Ruby: Perl -> Ruby source, run on CRuby or (as picoruby-ppism) on PicoRuby"
  spec.homepage = "https://github.com/bash0C7/mruby_pl"
  spec.required_ruby_version = ">= 3.4"
  spec.files    = Dir["lib/**/*.{rb,txt}", "README.md", "LICENSE*"]
  # Ruby -> Perl (lib/ppism/ruby_to_perl) parses Ruby with prism, bundled
  # with Ruby 3.4; Perl -> Ruby needs nothing beyond the standard library.
  spec.add_dependency "prism"
end
