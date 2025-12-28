# frozen_string_literal: true

require_relative '../../common/time_unit'

module BreakTimer
  module Daemon
    module Util
      # A countdown timer that counts seconds from a start time down to 0.
      # Uses "wall-clock" time instead of monotonic time, so it will count
      # regardless of system state.
      class Countdown
        module State
          STOPPED = 0
          PAUSED = 1
          COUNTING = 2
        end

        attr_reader :state

        def initialize(base_duration)
          @base_duration = base_duration
          reset
        end

        def serialize
          serialized_time_counted = [0, Common::TimeUnit.get_real_time_seconds - @start_time].max.to_i

          [
            @state,
            @start_time,
            @stop_time_elapsed,
            @penalty,
            serialized_time_counted
          ].join(',')
        end

        def deserialize(data, persistent: false)
          parts = data.split(',').map(&:to_i)
          serialized_state = parts[0]

          case serialized_state
          when State::STOPPED
            reset
          when State::PAUSED
            pause
          when State::COUNTING
            start
          end

          @stop_time_elapsed = parts[2]
          @penalty = parts[3]

          if persistent
            @start_time = parts[1]
          elsif serialized_state == State::COUNTING
            advance_time(parts[4])
          end
        end

        def reset
          @penalty = 0
          @stop_time_elapsed = 0
          @state = State::STOPPED
          @start_time = 0
        end

        def start
          start_from(0)
        end

        def start_from(start_offset)
          reset
          continue_from(start_offset)
        end

        def pause
          @stop_time_elapsed = get_time_elapsed
          @state = State::PAUSED
        end

        def continue
          continue_from(0) if @state < State::COUNTING
        end

        def continue_from(start_offset)
          return unless @state < State::COUNTING

          now = Common::TimeUnit.get_real_time_seconds
          @start_time = now + start_offset
          @state = State::COUNTING
        end

        def cancel_pause
          return unless @state == State::PAUSED

          @stop_time_elapsed = 0
          @state = State::COUNTING
        end

        def advance_time(seconds_off)
          now = Common::TimeUnit.get_real_time_seconds
          if @state == State::COUNTING
            @start_time = now - seconds_off
          else
            @stop_time_elapsed += seconds_off
          end
        end

        def penalty=(penalty)
          @penalty = penalty
        end

        def penalty
          @penalty
        end

        def counting?
          @state == State::COUNTING
        end

        def set_base_duration(base_duration)
          @base_duration = base_duration
        end

        def duration
          [0, @base_duration + @penalty].max
        end

        def get_time_elapsed
          time_elapsed = @stop_time_elapsed

          if @state == State::COUNTING
            now = Common::TimeUnit.get_real_time_seconds
            time_elapsed += (now - @start_time).to_i
          end

          [0, time_elapsed].max
        end

        def get_time_remaining
          [0, duration - get_time_elapsed].max
        end

        def finished?
          get_time_remaining.zero?
        end
      end
    end
  end
end
