MRuby::Gem::Specification.new('picoruby-prism-ast') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Prism.parse for mruby: the tree mruby-compiler parses, as Ruby objects'
  spec.add_dependency 'mruby-compiler'

  # The tree is mruby-compiler's own prism, so the nodes, their fields and
  # their C structs come from that prism's config.yml, read here at build
  # time: a prism upgrade in mruby-compiler is picked up by rebuilding.
  compiler_dir = "#{MRUBY_ROOT}/mrbgems/mruby-compiler"
  prism_dir = "#{compiler_dir}/lib/prism"
  gen_dir = "#{build_dir}/gen"

  cc.include_paths << "#{compiler_dir}/include"
  cc.include_paths << "#{build.build_root}/prism/include"
  cc.include_paths << "#{prism_dir}/include"
  cc.include_paths << gen_dir
  # The same allocator wiring as mruby-compiler: prism's arenas come from the
  # mrb_state's allocator (prism_xallocator.h).
  cc.defines << 'PRISM_XALLOCATOR'
  cc.defines << 'MRC_TARGET_MRUBY' unless cc.defines.flatten.include?('MRC_TARGET_MRUBYC')

  generated = {
    "#{dir}/templates/nodes.c.erb" => "#{gen_dir}/prism_ast_nodes.inc",
    "#{dir}/templates/nodes.rb.erb" => "#{gen_dir}/prism_ast_nodes.rb",
  }
  config = "#{prism_dir}/config.yml"
  unless (Rake.application.top_level_tasks - %w(clean deep_clean)).empty?
    stale = generated.select do |erb, out|
      !File.exist?(out) || [erb, config, __FILE__].any? { |f| File.mtime(f) > File.mtime(out) }
    end
    unless stale.empty?
      require 'erb'
      require "#{prism_dir}/templates/template.rb"
      locals = Prism::Template.send(:locals)
      FileUtils.mkdir_p(gen_dir)
      stale.each do |erb, out|
        File.write(out, ERB.new(File.read(erb), trim_mode: '-').result_with_hash(locals))
      end
    end
  end

  spec.rbfiles = ["#{dir}/mrblib/prism.rb", generated["#{dir}/templates/nodes.rb.erb"]]
end
