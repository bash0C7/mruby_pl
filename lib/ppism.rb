# ppism for CRuby: the same files picoruby-ppism compiles into PicoRuby, in
# the same order (lib/ppism/files.txt). PicoRuby has no require, so the files
# never require each other; only racc_parser needs racc_runtime loaded first.
File.readlines(File.join(__dir__, "ppism", "files.txt"), chomp: true).each do |name|
  require_relative "ppism/#{name}"
end
