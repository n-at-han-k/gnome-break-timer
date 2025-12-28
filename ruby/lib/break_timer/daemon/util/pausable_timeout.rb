# frozen_string_literal: true

require 'gi'

Gtk = GI.load('Gtk', '4.0')
GLib = GI.load('GLib')

require_relative '../../common/time_unit'

module BreakTimer
  module Daemon
    module Util
      # Calls a function continuously with a particular interval, in seconds.
      class PausableTimeout
        attr_reader :frequency

        def initialize(frequency, &callback)
          @callback = callback
          @frequency = frequency
          @source_id = nil
          @last_time = 0
        end

        def serialize
          [@frequency, @last_time].join(',')
        end

        def deserialize(data)
          parts = data.split(',')
          @frequency = parts[0].to_i
          @last_time = parts[1].to_i
        end

        def run_once
          timeout_wrapper
        end

        def start
          stop if running?

          @last_time = Common::TimeUnit.get_monotonic_time
          @source_id = GLib.timeout_add_seconds(@frequency) do
            timeout_wrapper
            GLib::SOURCE_CONTINUE
          end
        end

        def set_frequency(frequency)
          @frequency = frequency
          start if running?
        end

        def stop
          return unless running?

          GLib.source_remove(@source_id)
          @source_id = nil
        end

        def running?
          !@source_id.nil? && @source_id.positive?
        end

        private

        def timeout_wrapper
          now = Common::TimeUnit.get_monotonic_time
          time_delta = now - @last_time
          @last_time = now

          delta_millisecs = time_delta / Common::TimeUnit::MILLISECONDS_IN_SECONDS
          @callback&.call(self, delta_millisecs.to_i)
        end
      end
    end
  end
end
