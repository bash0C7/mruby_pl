class Shape
  attr_reader :name
  def initialize(name)
    @name = name
  end

  def area = 0

  def to_s
    format("%-9s area %6.2f", name, area)
  end

  def self.describe(shapes)
    shapes.each { |s| yield s }
  end
end

class Rect < Shape
  def initialize(w, h)
    super("rect")
    @w = w
    @h = h
  end

  def area = (@w * @h).to_f
end

class Square < Rect
  def initialize(side)
    super(side, side)
    @name = "square"
  end
end

class Circle < Shape
  def initialize(r)
    super("circle")
    @r = r
  end

  def area = 3.14159 * @r * @r
end

def largest(shapes)
  best = shapes.first
  shapes.each { |s| best = s if s.area > best.area }
  best
end

shapes = [Rect.new(3, 4), Square.new(2), Circle.new(1.5)]
Shape.describe(shapes) { |s| puts s }
puts "largest: #{largest(shapes).name}"
total = shapes.sum { |s| s.area }
puts format("total: %.2f", total)
