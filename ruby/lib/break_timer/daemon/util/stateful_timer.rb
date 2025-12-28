# frozen_string_literal: true

require_relative '../../common/time_unit'

module BreakTimer
  module Daemon
    module Util
      # A timer that tracks elapsed time with the ability to pause, resume, and lap.
      class StatefulTimer
        module State
          STOPPED = 0
          RUNNING = 1
          FROZEN = 2
        end

        def initialize
          @state = State::STOPPED
          @start_time = 0
          @lap_start_time = 0
          @freeze_time = 0
          @last_lap_time = 0
        end

        def serialize
          [
            @state,
            @start_time,
            @lap_start_time,
            @freeze_time,
            @last_lap_time
          ].join(',')
        end

        def deserialize(data)
          parts = data.split(',').map(&:to_i)
          @state = parts[0]
          @start_time = parts[1]
          @lap_start_time = parts[2]
          @freeze_time = parts[3]
          @last_lap_time = parts[4]
        end

        def reset
          @state = State::STOPPED
          @start_time = 0
          @lap_start_time = 0
          @freeze_time = 0
          @last_lap_time = 0
        end

        def start
          return if @state == State::RUNNING

          now = get_time
          @start_time = now
          @lap_start_time = now
          @state = State::RUNNING
        end

        def start_lap
          return unless @state == State::RUNNING

          now = get_time
          @last_lap_time = now - @lap_start_time
          @lap_start_time = now
        end

        def freeze
          return if @state == State::FROZEN || @state == State::STOPPED

          @freeze_time = get_time
          @state = State::FROZEN
        end

        def unfreeze
          return unless @state == State::FROZEN

          now = get_time
          frozen_duration = now - @freeze_time
          @start_time += frozen_duration
          @lap_start_time += frozen_duration
          @state = State::RUNNING
        end

        def stopped?
          @state == State::STOPPED
        end

        def running?
          @state == State::RUNNING
        end

        def frozen?
          @state == State::FROZEN
        end

        def elapsed
          return 0 if @state == State::STOPPED

          time = @state == State::FROZEN ? @freeze_time : get_time
          time - @start_time
        end

        def lap_time
          return 0 if @state == State::STOPPED

          time = @state == State::FROZEN ? @freeze_time : get_time
          time - @lap_start_time
        end

        def last_lap_time
          @last_lap_time
        end

        private

        def get_time
          Common::TimeUnit.get_monotonic_time_seconds
        end
      end
    end
  end
end
