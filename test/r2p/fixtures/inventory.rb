stock = {apple: 3, banana: 0, cherry: 12}
prices = {apple: 1.5, banana: 0.25, cherry: 0.1}
total = 0.0
stock.each do |item, qty|
  status = case qty
           when 0 then "sold out"
           when 1..5 then "few"
           else "plenty"
           end
  value = qty * prices[item]
  total += value
  puts format("%-7s %3d  %-8s %6.2f", item, qty, status, value)
end
puts "total: #{total}"
puts "items: #{stock.keys.join(", ")}"
