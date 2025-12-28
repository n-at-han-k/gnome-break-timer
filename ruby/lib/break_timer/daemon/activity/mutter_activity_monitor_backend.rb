# frozen_string_literal: true

require_relative '../../common/i_mutter_idle_monitor'
require_relative '../../common/time_unit'

module BreakTimer
  module Daemon
    module Activity
      # Activity monitor backend using Mutter's IdleMonitor
      class MutterActivityMonitorBackend < ActivityMonitorBackend
        IDLE_POLL_FREQUENCY_SECONDS = 1
        SLEEP_DETECTION_THRESHOLD_SECONDS = 10

        def initialize
          super
          @idle_monitor = nil
          @last_poll_time = nil
          @accumulated_sleep_time = 0
        end

        def init
          @idle_monitor = Common::IMutterIdleMonitor::Client.new
          @last_poll_time = Common::TimeUnit.get_monotonic_time_seconds
          true
        rescue StandardError => e
          warn "Failed to initialize Mutter IdleMonitor: #{e.message}"
          false
        end

        def serialize
          data = super
          data['last_poll_time'] = @last_poll_time
          data['accumulated_sleep_time'] = @accumulated_sleep_time
          data
        end

        def deserialize(data)
          super
          @last_poll_time = data&.fetch('last_poll_time', Common::TimeUnit.get_monotonic_time_seconds)
          @accumulated_sleep_time = data&.fetch('accumulated_sleep_time', 0)
        end

        def get_idle_seconds
          return 0 unless @idle_monitor

          detect_sleep
          @idle_monitor.get_idle_seconds
        end

        def pop_sleep_time
          sleep_time = @accumulated_sleep_time
          @accumulated_sleep_time = 0
          sleep_time
        end

        private

        def detect_sleep
          now = Common::TimeUnit.get_monotonic_time_seconds
          return unless @last_poll_time

          elapsed = now - @last_poll_time

          if elapsed > SLEEP_DETECTION_THRESHOLD_SECONDS
            @accumulated_sleep_time += elapsed
          end

          @last_poll_time = now
        end
      end
    end
  end
end
