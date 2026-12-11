MRuby::Gem::Specification.new('picoruby-prism-ast') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Prism.parse for mruby: the tree mruby-compiler parses, as Ruby objects'
  spec.add_dependency 'mruby-compiler'

  # The tree is mruby-compiler's own prism, so the nodes, their fields and
  # their C structs come from that prism's config.yml, read here at build
  # time: a prism upgrade in mruby-compiler is picked up by rebuilding.
  compiler_dir = "#{MRUBY_ROOT}/mrbgems/mruby-compiler"
  # Newer mruby-compiler keeps prism's sources in vendor/prism; older ones
  # fetch it as a git submodule into lib/prism, possibly after this is read.
  prism_dir = ["#{compiler_dir}/vendor/prism", "#{compiler_dir}/lib/prism"]
    .find { |d| File.exist?("#{d}/config.yml") } || "#{compiler_dir}/lib/prism"
  gen_dir = "#{build_dir}/gen"

  cc.include_paths << "#{compiler_dir}/include"
  cc.include_paths << "#{build.build_root}/prism/include"
  cc.include_paths << "#{prism_dir}/include"
  # The same allocator wiring as mruby-compiler: prism's arenas come from the
  # mrb_state's allocator (prism_xallocator.h).
  cc.defines << 'PRISM_XALLOCATOR'
  cc.defines << 'MRC_TARGET_MRUBY' unless cc.defines.flatten.include?('MRC_TARGET_MRUBYC')

  # Generated when the build runs, not when this file is read: mruby-compiler
  # fetches its prism (a git submodule) while its own spec is set up, which
  # can come after this one.
  gen_c = "#{gen_dir}/prism_ast_nodes.c"
  gen_rb = "#{gen_dir}/prism_ast_nodes.rb"
  config = "#{prism_dir}/config.yml"
  template_rb = "#{prism_dir}/templates/template.rb"
  { gen_c => "#{dir}/templates/nodes.c.erb", gen_rb => "#{dir}/templates/nodes.rb.erb" }.each do |out, erb|
    file out => [erb, __FILE__] do
      require 'erb'
      require template_rb
      FileUtils.mkdir_p(gen_dir)
      File.write(out, ERB.new(File.read(erb), trim_mode: '-').result_with_hash(Prism::Template.send(:locals)))
    end
    # config.yml is only there once mruby-compiler has fetched prism.
    file out => config if File.exist?(config)
  end
  # The gem's compile rules take a source from the build dir too.
  objs << objfile(gen_c.pathmap("%X"))

  spec.rbfiles = ["#{dir}/mrblib/prism.rb", gen_rb]
end
