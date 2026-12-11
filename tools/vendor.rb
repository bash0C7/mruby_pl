# Brings each tree under vendor/ to its commit in vendor.yml. A tree already
# at its commit is left alone, so this needs no network once vendor/ is set up.
# A missing or moved tree is fetched at that commit only (with its submodules
# for picoruby), and spinel is built.
#
#   ruby tools/vendor.rb             # picorake vendor runs this
#   ruby tools/vendor.rb picoruby    # only the trees named
require "yaml"
require "fileutils"
require "open3"

module Vendor
  ROOT = File.expand_path("..", __dir__)
  PINS = YAML.load_file(File.join(ROOT, "vendor.yml"))

  def self.dir(name) = File.join(ROOT, "vendor", name)

  def self.run(*cmd, chdir: ROOT)
    system(*cmd, chdir:) or abort "failed: #{cmd.join(" ")}"
  end

  def self.head(name)
    return nil unless File.exist?(File.join(dir(name), ".git"))
    out, status = Open3.capture2("git", "-C", dir(name), "rev-parse", "HEAD")
    status.success? ? out.strip : nil
  end

  # spinel's commit is the one spinel-mrbgem is verified against.
  def self.ref(name)
    return PINS.fetch(name)["ref"] unless name == "spinel"
    File.read(File.join(dir("spinel-mrbgem"), "spinel.pin")).strip
  end

  def self.fetch(name, ref)
    d = dir(name)
    run "git", "init", "--quiet", d unless File.exist?(File.join(d, ".git"))
    run "git", "-C", d, "fetch", "--quiet", "--depth", "1", PINS.fetch(name)["url"], ref
    run "git", "-C", d, "checkout", "--quiet", "--force", "FETCH_HEAD"
  end

  # Things a checkout does not carry: picoruby's submodules and the prism
  # headers its templates generate, and spinel's binary.
  def self.finish(name)
    case name
    when "picoruby"
      run "git", "-C", dir(name), "submodule", "update", "--init", "--recursive", "--depth", "1"
      Dir[File.join(dir(name), "mrbgems", "**", "prism", "templates", "template.rb")].each do |t|
        prism = File.dirname(t, 2)
        run RbConfig.ruby, "templates/template.rb", chdir: prism unless File.exist?(File.join(prism, "include", "prism", "ast.h"))
      end
    when "spinel"
      unless File.executable?(File.join(dir(name), "bin", "spinel"))
        run "make", "-C", dir(name), "deps"
        run "make", "-C", dir(name)
      end
    end
  end

  # A tree counts as there only when finished, so a failed build is retried.
  def self.ready?(name, want)
    head(name) == want && (name != "spinel" || File.executable?(File.join(dir(name), "bin", "spinel")))
  end

  def self.sync(names)
    names.each do |name|
      want = ref(name)
      if ready?(name, want)
        puts "#{name}: #{want[0, 8]}"
        next
      end
      puts "#{name}: #{head(name)&.[](0, 8) || "absent"} -> #{want[0, 8]}"
      fetch(name, want) unless head(name) == want
      finish(name)
    end
  end
end

# spinel-mrbgem comes before spinel, whose commit it names.
Vendor.sync(ARGV.empty? ? %w[picoruby spinel-mrbgem spinel] : ARGV) if $PROGRAM_NAME == __FILE__
