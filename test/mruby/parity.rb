# Run by host mruby: mruby test/mruby/parity.rb <test dir>
# Compares every strategy built into this mruby with :descent.
dir = ARGV[0]
eval(File.open("#{dir}/parity/corpus.rb") { |f| f.read })

sources = PARITY_SOURCES.map { |s| [s.inspect, s] }
Dir.entries("#{dir}/fixtures").sort.each do |name|
  next unless name.end_with?(".pl")
  sources << [name, File.open("#{dir}/fixtures/#{name}") { |f| f.read }]
end

sources += parity_probe_sources(dir)

failures = []
strategies = Ppism.available_parsers - [:descent]
strategies.each do |strategy|
  sources.each do |label, src|
    expected = Ppism.parse(src).value
    actual = Ppism.parse(src, parser: strategy)
    if !actual.success?
      failures << "#{strategy} rejected #{label}: #{actual.errors[0].message}"
    elsif actual.value != expected
      failures << "#{strategy} tree differs for #{label}\n  expected: #{expected.inspect}\n  actual:   #{actual.value.inspect}"
    end
  end
  PARITY_ERRORS.each do |src|
    failures << "#{strategy} accepted #{src.inspect}" if Ppism.parse(src, parser: strategy).success?
  end
end

if failures.empty?
  puts "parity: ok (#{strategies.empty? ? "no other strategies built in" : strategies.join(", ")}; #{sources.size} sources)"
else
  puts failures
  raise "parity failed"
end
