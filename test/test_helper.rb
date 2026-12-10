require "minitest/autorun"

Dir[File.expand_path("../picoruby-ppism/mrblib/*.rb", __dir__)].sort.each { |f| load f }
