def fib(n)
  return n if n < 2
  fib(n - 1) + fib(n - 2)
end

puts "fib(20) = #{fib(20)}"
memo = {0 => 0, 1 => 1}
2.upto(90) { |i| memo[i] = memo[i - 1] + memo[i - 2] }
puts "fib(90) = #{memo[90]}"
