#--
# Copyright (c) 1999-2006 Minero Aoki
#
# This program is free software.
# You can distribute/modify this program under the same terms of ruby.
#
# As a special exception, when this code is copied by Racc
# into a Racc output file, you may use that output file
# without restriction.
#++
#
# Racc runtime (lib/racc/parser.rb of the racc gem 1.8.1), ported to run on
# the mruby VM that PicoRuby uses. Racc is distributed under the Ruby's
# license or the 2-clause BSDL (see COPYING and BSDL in the racc gem).
#
# Changes from the original, so that it loads in PicoRuby:
# - No `require`: picoruby-ppism compiles the files of lib/ppism into one irep.
# - No cparse (C extension) and no JRuby branch: only the pure Ruby core.
#   do_parse calls the Ruby core directly instead of it being built
#   with class_eval on a string, because PicoRuby has no string eval.
# - Lives in Ppism::RaccRuntime, not Racc, so that under CRuby the tests load
#   this very file and do not pick up the racc gem's Racc::Parser.
# - `defined?(@ivar)` and `sprintf` are replaced by nil checks and string
#   interpolation, so neither `defined?` support nor mruby-sprintf is needed.
# - The toplevel ::ParseError alias is not made: it would leak into Object.
# - Only what RaccParser reaches is kept. Gone: the yyparse entry point, the
#   debug output (the parser is generated with Racc_debug_parser = false, so
#   @yydebug is never set), yyerror / yyaccept / yyerrok (no grammar action
#   calls them) and the runtime version and type constants. The parsing core
#   is left as it is, so a newer racc's can be compared line by line.
# Uses catch/throw, which comes from mruby-catch (see mrbgem.rake).

module Ppism
  module RaccRuntime
    VERSION = '1.8.1'

    class ParseError < StandardError; end

    class Parser

      def _racc_setup
        arg = self.class::Racc_arg
        arg[13] = true if arg.size < 14
        arg
      end

      def _racc_init_sysvars
        @racc_state  = [0]
        @racc_tstack = []
        @racc_vstack = []

        @racc_t = nil
        @racc_val = nil

        @racc_read_next = true

        @racc_user_yyerror = false
        @racc_error_status = 0
      end

      # The entry point of the parser. This method is used with #next_token.
      def do_parse
        _racc_do_parse_rb(_racc_setup(), false)
      end

      # The method to fetch next token: [TOKEN_SYMBOL, VALUE], false at the end.
      def next_token
        raise NotImplementedError, "#{self.class}\#next_token is not defined"
      end

      def _racc_do_parse_rb(arg, in_debug)
        action_table, action_check, action_default, action_pointer,
        _,            _,            _,              _,
        _,            _,            token_table,    * = arg

        _racc_init_sysvars
        tok = act = i = nil

        catch(:racc_end_parse) {
          while true
            if i = action_pointer[@racc_state[-1]]
              if @racc_read_next
                if @racc_t != 0   # not EOF
                  tok, @racc_val = next_token()
                  unless tok      # EOF
                    @racc_t = 0
                  else
                    @racc_t = (token_table[tok] or 1)   # error token
                  end
                  @racc_read_next = false
                end
              end
              i += @racc_t
              unless i >= 0 and
                     act = action_table[i] and
                     action_check[i] == @racc_state[-1]
                act = action_default[@racc_state[-1]]
              end
            else
              act = action_default[@racc_state[-1]]
            end
            while act = _racc_evalact(act, arg)
              ;
            end
          end
        }
      end

      ###
      ### common
      ###

      def _racc_evalact(act, arg)
        action_table, action_check, _, action_pointer,
        _,            _,            _, _,
        _,            _,            _, shift_n,
        reduce_n,     * = arg
        nerr = 0   # tmp

        if act > 0 and act < shift_n
          #
          # shift
          #
          if @racc_error_status > 0
            @racc_error_status -= 1 unless @racc_t <= 1 # error token or EOF
          end
          @racc_vstack.push @racc_val
          @racc_state.push act
          @racc_read_next = true

        elsif act < 0 and act > -reduce_n
          #
          # reduce
          #
          code = catch(:racc_jump) {
            @racc_state.push _racc_do_reduce(arg, act)
            false
          }
          if code
            case code
            when 1 # yyerror
              @racc_user_yyerror = true   # user_yyerror
              return -reduce_n
            when 2 # yyaccept
              return shift_n
            else
              raise '[Racc Bug] unknown jump code'
            end
          end

        elsif act == shift_n
          #
          # accept
          #
          throw :racc_end_parse, @racc_vstack[0]

        elsif act == -reduce_n
          #
          # error
          #
          case @racc_error_status
          when 0
            unless arg[21]    # user_yyerror
              nerr += 1
              on_error @racc_t, @racc_val, @racc_vstack
            end
          when 3
            if @racc_t == 0   # is $
              # We're at EOF, and another error occurred immediately after
              # attempting auto-recovery
              throw :racc_end_parse, nil
            end
            @racc_read_next = true
          end
          @racc_user_yyerror = false
          @racc_error_status = 3
          while true
            if i = action_pointer[@racc_state[-1]]
              i += 1   # error token
              if  i >= 0 and
                  (act = action_table[i]) and
                  action_check[i] == @racc_state[-1]
                break
              end
            end
            throw :racc_end_parse, nil if @racc_state.size <= 1
            @racc_state.pop
            @racc_vstack.pop
          end
          return act

        else
          raise "[Racc Bug] unknown action #{act.inspect}"
        end

        nil
      end

      def _racc_do_reduce(arg, act)
        _,          _,            _,            _,
        goto_table, goto_check,   goto_default, goto_pointer,
        nt_base,    reduce_table, _,            _,
        _,          use_result,   * = arg

        state = @racc_state
        vstack = @racc_vstack
        tstack = @racc_tstack

        i = act * -3
        len       = reduce_table[i]
        reduce_to = reduce_table[i+1]
        method_id = reduce_table[i+2]
        void_array = []

        tmp_v = vstack[-len, len]
        vstack[-len, len] = void_array
        state[-len, len]  = void_array

        # tstack must be updated AFTER method call
        if use_result
          vstack.push __send__(method_id, tmp_v, vstack, tmp_v[0])
        else
          vstack.push __send__(method_id, tmp_v, vstack)
        end
        tstack.push reduce_to

        k1 = reduce_to - nt_base
        if i = goto_pointer[k1]
          i += state[-1]
          if i >= 0 and (curstate = goto_table[i]) and goto_check[i] == k1
            return curstate
          end
        end
        goto_default[k1]
      end

      # This method is called when a parse error is found.
      #
      # ERROR_TOKEN_ID is an internal ID of token which caused error.
      # You can get string representation of this ID by calling
      # #token_to_str.
      #
      # ERROR_VALUE is a value of error token.
      #
      # value_stack is a stack of symbol values.
      # DO NOT MODIFY this object.
      #
      # This method raises ParseError by default.
      #
      # If this method returns, parsers enter "error recovering mode".
      def on_error(t, val, vstack)
        raise ParseError, "parse error on value #{val.inspect} (#{token_to_str(t) || '?'})"
      end

      # Convert internal ID of token symbol to the string.
      def token_to_str(t)
        self.class::Racc_token_to_s_table[t]
      end

    end
  end
end
