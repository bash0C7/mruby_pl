require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.test_files = FileList["test/**/*_test.rb"]
  t.warning = false
end

task default: :test

PICORUBY_DIR = ENV["PICORUBY_DIR"] || File.expand_path("~/ghq/github.com/bash0C7/picoruby")
MRUBY_SRC = File.join(PICORUBY_DIR, "mrbgems/picoruby-mruby/lib/mruby")

namespace :mruby do
  desc "Build host mruby with picoruby-ppism into build/mruby"
  task :build do
    env = {
      "MRUBY_CONFIG" => File.expand_path("build_config/host.rb", __dir__),
      "MRUBY_BUILD_DIR" => File.expand_path("build/mruby", __dir__),
    }
    Bundler.with_unbundled_env do
      sh env, "rake", "-j8", chdir: MRUBY_SRC
    end
  end
end

# mruby bakes mrblib into the binary, so the mruby tests need a fresh build.
task test: "mruby:build"
