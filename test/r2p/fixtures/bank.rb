class InsufficientFunds < StandardError
  attr_reader :shortfall
  def initialize(shortfall)
    @shortfall = shortfall
    super("short by #{shortfall}")
  end
end

class Account
  attr_reader :owner, :balance
  def initialize(owner, balance = 0)
    @owner = owner
    @balance = balance
    @history = []
  end

  def deposit(amount)
    raise ArgumentError, "amount must be positive" unless amount > 0
    @balance += amount
    @history << "+#{amount}"
    self
  end

  def withdraw(amount)
    raise InsufficientFunds.new(amount - @balance) if amount > @balance
    @balance -= amount
    @history << "-#{amount}"
    self
  end

  def each_entry
    @history.each_with_index { |h, i| yield i + 1, h }
  end

  def to_s = "#{owner}: #{balance}"
end

acct = Account.new("alice", 100)
acct.deposit(50).withdraw(30)
[500, -5, 20].each do |n|
  begin
    n > 0 ? acct.withdraw(n) : acct.deposit(n)
    puts "ok #{n}"
  rescue InsufficientFunds => e
    puts "#{e.message} (needs #{e.shortfall} more)"
  rescue ArgumentError => e
    puts "#{e.class}: #{e.message}"
  ensure
    puts "  now #{acct}"
  end
end
acct.each_entry { |no, entry| puts "#{no}. #{entry}" }
