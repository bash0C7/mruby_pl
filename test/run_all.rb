# Loads every test file; the picorake `test` task runs this with CRuby.
Dir[File.expand_path("**/*_test.rb", __dir__)].sort.each { |f| require f }
