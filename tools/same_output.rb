# Checks that a change leaves what ppism generates as it was: records every
# Perl source the tests give Ppism and every Ruby source they give
# Ppism::RubyToPerl.convert, then writes what one lib makes of them, to
# compare with another lib's.
#
#   ruby tools/same_output.rb record sources.marshal        # on the lib before
#   ruby -I<lib> tools/same_output.rb dump sources.marshal DIR
#   diff -r BEFORE_DIR AFTER_DIR                             # nothing: the same
#
# record runs test/run_all.rb in this process; the tests that run host mruby
# need build/mruby (picorake mruby:build), but the sources come from CRuby.
mode, store, dir = ARGV

case mode
when "record"
  $LOAD_PATH.unshift(File.expand_path("../lib", __dir__), File.expand_path("../test", __dir__))
  require "ppism"
  require "ppism/ruby_to_perl"
  perl = []
  ruby = []
  Ppism.singleton_class.prepend(Module.new do
    # Every way in (parse, to_ruby, run, capture, demo) goes through here.
    define_method(:parse_with_data) do |src, parser|
      perl << [src, parser]
      super(src, parser)
    end
  end)
  Ppism::RubyToPerl.singleton_class.prepend(Module.new do
    define_method(:convert) do |src|
      ruby << src
      super(src)
    end
  end)
  at_exit do
    File.binwrite(store, Marshal.dump({ perl: perl.uniq, ruby: ruby.uniq }))
    warn "recorded #{perl.uniq.size} Perl and #{ruby.uniq.size} Ruby sources into #{store}"
  end
  ARGV.clear
  require "run_all"
when "dump"
  require "ppism"
  require "ppism/ruby_to_perl"
  require "fileutils"
  sources = Marshal.load(File.binread(store))
  FileUtils.mkdir_p(dir)
  sources[:perl].each_with_index do |(src, parser), i|
    out = begin
      Ppism.to_ruby(src, parser: parser)
    rescue StandardError => e
      "ERROR #{e.class}: #{e.message}"
    end
    File.binwrite(File.join(dir, format("perl_%05d.rb", i)), out)
  end
  sources[:ruby].each_with_index do |src, i|
    out = begin
      Ppism::RubyToPerl.convert(src)
    rescue StandardError => e
      "ERROR #{e.class}: #{e.message}"
    end
    File.binwrite(File.join(dir, format("ruby_%05d.pl", i)), out)
  end
  puts "#{sources[:perl].size} Perl and #{sources[:ruby].size} Ruby sources into #{dir}"
else
  abort "usage: ruby tools/same_output.rb record STORE | ruby -I<lib> tools/same_output.rb dump STORE DIR"
end
