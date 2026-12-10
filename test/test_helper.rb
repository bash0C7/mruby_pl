require "minitest/autorun"

Dir[File.expand_path("../picoruby-ppism/mrblib/*.rb", __dir__)].sort.each { |f| load f }

require "open3"
require "tempfile"

MRUBY_BIN = File.expand_path("../build/mruby/host/bin/mruby", __dir__)

def run_mruby(script_path, *args)
  out, status = Open3.capture2e(MRUBY_BIN, script_path, *args)
  [out, status]
end

def run_mruby_code(code)
  Tempfile.create(["ppism", ".rb"]) do |f|
    f.write(code)
    f.flush
    run_mruby(f.path)
  end
end
