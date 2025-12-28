# frozen_string_literal: true

module BreakTimer
  module Common
    # Time unit constants and utilities
    module TimeUnit
      MILLISECONDS_IN_SECONDS = 1000
      MICROSECONDS_IN_SECONDS = 1_000_000
      MICROSECONDS_IN_MILLISECONDS = 1000

      class << self
        attr_accessor :do_override_time, :override_real_time, :override_monotonic_time

        def get_real_time
          if @do_override_time
            @override_real_time
          else
            (Time.now.to_f * MICROSECONDS_IN_SECONDS).to_i
          end
        end

        def get_real_time_ms
          get_real_time / MILLISECONDS_IN_SECONDS
        end

        def get_real_time_seconds
          get_real_time / MICROSECONDS_IN_SECONDS
        end

        def get_monotonic_time
          if @do_override_time
            @override_monotonic_time
          else
            (Process.clock_gettime(Process::CLOCK_MONOTONIC) * MICROSECONDS_IN_SECONDS).to_i
          end
        end

        def get_monotonic_time_ms
          get_monotonic_time / MILLISECONDS_IN_SECONDS
        end

        def get_monotonic_time_seconds
          get_monotonic_time / MICROSECONDS_IN_SECONDS
        end
      end

      # Initialize class variables
      @do_override_time = false
      @override_real_time = 0
      @override_monotonic_time = 0
    end
  end
end
