# frozen_string_literal: true

module BreakTimer
  module Daemon
    module Activity
      # Abstract backend for activity monitoring
      class ActivityMonitorBackend
        def initialize
          @last_sleep_time = nil
        end

        def init
          # Override in subclass
          true
        end

        def serialize
          {
            'last_sleep_time' => @last_sleep_time
          }
        end

        def deserialize(data)
          @last_sleep_time = data&.fetch('last_sleep_time', nil)
        end

        # Get the current idle time in seconds
        def get_idle_seconds
          raise NotImplementedError, 'Subclass must implement get_idle_seconds'
        end

        # Pop accumulated sleep time since last call
        def pop_sleep_time
          raise NotImplementedError, 'Subclass must implement pop_sleep_time'
        end
      end
    end
  end
end
