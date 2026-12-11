text = "the quick brown fox jumps over the lazy dog the fox"
counts = Hash.new(0)
text.split.each { |w| counts[w] += 1 }
counts.each do |word, n|
  puts "#{word.ljust(6)} #{"*" * n}"
end
top = counts.keys.select { |w| counts[w] > 1 }.sort
puts "repeated: #{top.join(", ")}"
p counts
