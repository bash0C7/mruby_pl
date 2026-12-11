# Every Ruby source the r2p tests convert, converted again on host mruby
# (picoruby-ppism-r2p over picoruby-prism-ast) in one mruby process, and
# compared with CRuby's Perl, Unsupported messages included.
#   bundle exec ruby tools/r2p_mruby_parity.rb
$LOAD_PATH.unshift File.expand_path("../test", __dir__)
require "r2p/helper"

SOURCES = []
module RecordSources
  def convert(src)
    SOURCES << src
    super
  end
end
Ppism::RubyToPerl.singleton_class.prepend(RecordSources)

Dir[File.expand_path("../test/r2p_*_test.rb", __dir__)].sort.each do |f|
  require f unless f.end_with?("r2p_mruby_test.rb")
end

SEP = "\n\0\n"
CONVERT = <<~'RUBY'
  def r2p_or_message(src)
    Ppism::RubyToPerl.convert(src)
  rescue Ppism::RubyToPerl::Unsupported => e
    "Unsupported: #{e.message}"
  end
RUBY

Minitest.after_run do
  srcs = SOURCES.uniq
  eval(CONVERT)
  expected = srcs.map { |s| r2p_or_message(s) }
  got = Tempfile.create(["r2p_parity", ".rb"]) do |f|
    f.write("#{CONVERT}\nprint #{srcs.inspect}.map { |s| r2p_or_message(s) }.join(#{SEP.inspect})\n")
    f.flush
    out, status = run_mruby(f.path)
    abort "mruby failed:\n#{out}" unless status.success?
    out.split(SEP, -1)
  end
  bad = srcs.each_index.reject { |i| got[i] == expected[i] }
  puts "r2p on mruby: #{srcs.size - bad.size}/#{srcs.size} sources give CRuby's Perl"
  bad.each { |i| puts "--- ruby\n#{srcs[i]}\n--- cruby\n#{expected[i]}\n--- mruby\n#{got[i]}" }
  exit 1 unless bad.empty?
end
