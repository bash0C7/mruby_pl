def prime?(n)
  return false if n < 2
  i = 2
  while i * i <= n
    return false if n % i == 0
    i += 1
  end
  true
end

primes = (1..50).select { |n| prime?(n) }
puts primes.join(" ")
puts "count=#{primes.size} sum=#{primes.sum} max=#{primes.max}"
twins = []
primes.each_with_index do |pr, i|
  nxt = primes[i + 1]
  twins << "#{pr}-#{nxt}" if nxt && nxt - pr == 2
end
p twins
