require_relative "test_helper"

# A Perl program ends with the status perl gives it: 0, the n of exit n (mod
# 256), or 255 after a die that nobody catches, whose message goes to STDERR.
# perl names the file in its messages where ppism says "-". (Read from stdin,
# perl would end a die with the errno its reading left, not 255.)
class ExitStatusTest < Minitest::Test
  RUNNER = File.expand_path("mruby/run_fixture.rb", __dir__)

  def perl(src)
    Tempfile.create(["exit", ".pl"]) do |f|
      f.write(src)
      f.flush
      out, err, status = Open3.capture3("/usr/bin/perl", f.path)
      [out, err.gsub(" at #{f.path} line ", " at - line "), status]
    end
  end

  def ppism(src)
    Tempfile.create(["exit", ".pl"]) do |f|
      f.write(src)
      f.flush
      Open3.capture3(MRUBY_BIN, RUNNER, f.path)
    end
  end

  def assert_like_perl(src, stderr: true)
    p_out, p_err, p_status = perl(src)
    m_out, m_err, m_status = ppism(src)
    assert_equal p_out, m_out, "stdout for: #{src}"
    assert_equal p_status.exitstatus, m_status.exitstatus, "status for: #{src} (stderr: #{m_err})"
    assert_equal p_err, m_err, "stderr for: #{src}" if stderr
  end

  def test_a_program_that_ends_normally
    assert_like_perl(%(print "a\\n";\n))
  end

  def test_exit_with_a_code
    assert_like_perl(%(print "a\\n";\nexit 3;\nprint "b\\n";\n))
  end

  def test_exit_wraps_at_256
    assert_like_perl(%(exit 257;\n))
  end

  def test_exit_inside_a_sub
    assert_like_perl(%(sub f { exit 4 }\nf();\nprint "no\\n";\n))
  end

  def test_die_with_a_newline
    assert_like_perl(%(print "a\\n";\ndie "boom\\n";\n))
  end

  def test_die_without_a_newline_names_the_line
    assert_like_perl(%(print "a\\n";\n\ndie "boom";\n))
  end

  def test_die_caught_by_eval_does_not_end_the_program
    assert_like_perl(%(eval { die "x\\n" };\nprint "after: $@";\n))
  end

  # perl adds " at - line N." to its own errors; ppism knows no line for them.
  def test_an_error_of_perl_itself_ends_with_255
    assert_like_perl(%(print "a\\n";\nmy $x = 1 / 0;\n), stderr: false)
    _, err, = ppism(%(my $x = 1 / 0;\n))
    assert_match(/\AIllegal division by zero/, err)
  end

  def test_run_returns_the_status_in_cruby
    assert_equal 0, Ppism.run("1;")
    assert_equal 3, Ppism.run("exit 3;")
    _, err = capture_io { assert_equal 255, Ppism.run(%(die "boom\\n";)) }
    assert_equal "boom\n", err
  end
end
