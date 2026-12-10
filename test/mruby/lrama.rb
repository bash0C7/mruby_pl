# Run by host mruby: mruby test/mruby/lrama.rb <test dir>
# What only the C strategy can get wrong: values lost to GC on a long
# input, and errors raised as Ppism::ParseError instead of escaping.
dir = ARGV[0]
failures = []

src = ""
Dir.entries("#{dir}/fixtures").sort.each do |name|
  next unless name.end_with?(".pl")
  src += File.open("#{dir}/fixtures/#{name}") { |f| f.read } + "\n"
end
# Big enough for many GC runs and arena resets during one parse.
big = src * 50
result = Ppism.parse(big, parser: :lrama)
GC.start
if !result.success?
  failures << "rejected the long input: #{result.errors[0].message}"
elsif result.value != Ppism.parse(big).value
  failures << "tree differs for the long input"
end

[
  ["1 +;\n", "line 1: unexpected ';'"],
  ["1;\nif (1) {\n  2;", "line 3: unexpected end of input"],
  ["$x->;", "line 1: unexpected ';' after '->'"],
  ["\"${x\";", "line 1: unterminated ${ in string"],
].each do |src, message|
  r = Ppism.parse(src, parser: :lrama)
  if r.success?
    failures << "accepted #{src.inspect}"
  elsif !r.errors[0].is_a?(Ppism::ParseError) || r.errors[0].message != message
    failures << "#{src.inspect}: expected #{message.inspect}, got #{r.errors[0].message.inspect}"
  end
end

if failures.empty?
  puts "lrama: ok"
else
  puts failures
  raise "lrama failed"
end
