# frozen_string_literal: true

require_relative '../break/break_controller'
require_relative '../util/countdown'
require_relative '../util/pausable_timeout'
require_relative '../util/stateful_timer'

module BreakTimer
  module Daemon
    module TimerBreak
      # A type of break that times user activity.
      # It activates after a particular amount of uninterrupted activity,
      # and the break is finished after a different amount of inactivity.
      class TimerBreakController < Break::BreakController
        attr_accessor :interval, :duration

        def initialize(activity_monitor, fuzzy_seconds: 0)
          super()
          @fuzzy_seconds = fuzzy_seconds
          @interval = 0
          @duration = 0

          @interval_countdown = Util::Countdown.new(@interval)
          @duration_countdown = Util::Countdown.new(@duration)
          @countdowns_timeout = Util::PausableTimeout.new(1) { |_timeout, _delta| update_countdowns }

          @counting_timer = Util::StatefulTimer.new
          @delayed_timer = Util::StatefulTimer.new

          @is_warned = false

          @counting_callbacks = []
          @delayed_callbacks = []

          setup_activity_callbacks(activity_monitor)
          setup_break_callbacks
        end

        def on_counting(&block)
          @counting_callbacks << block
        end

        def on_delayed(&block)
          @delayed_callbacks << block
        end

        def interval=(value)
          @interval = value
          @interval_countdown.set_base_duration(value)
        end

        def duration=(value)
          old_duration = @duration
          @duration = value
          @duration_countdown.set_base_duration(value)
          # Unwarn if new duration is shorter than old one
          unwarn if @state == State::WAITING && value < old_duration
        end

        def serialize
          data = super
          data['interval_countdown'] = @interval_countdown.serialize
          data['duration_countdown'] = @duration_countdown.serialize
          data['countdowns_timeout'] = @countdowns_timeout.serialize
          data['counting_timer'] = @counting_timer.serialize
          data['delayed_timer'] = @delayed_timer.serialize
          data
        end

        def deserialize(data)
          super
          @interval_countdown.deserialize(data['interval_countdown']) if data['interval_countdown']
          @duration_countdown.deserialize(data['duration_countdown']) if data['duration_countdown']
          @countdowns_timeout.deserialize(data['countdowns_timeout']) if data['countdowns_timeout']
          @counting_timer.deserialize(data['counting_timer']) if data['counting_timer']
          @delayed_timer.deserialize(data['delayed_timer']) if data['delayed_timer']
        end

        def starts_in
          @interval_countdown.get_time_remaining
        end

        def time_remaining
          @duration_countdown.get_time_remaining
        end

        def postpone(resume_after)
          skip
          @interval_countdown.continue_from(resume_after - @interval)
        end

        def current_duration
          @duration_countdown.duration
        end

        private

        def setup_activity_callbacks(activity_monitor)
          activity_monitor.on_detected_activity do |activity|
            detected_activity_cb(activity)
          end

          activity_monitor.on_detected_idle do |activity|
            detected_idle_cb(activity)
          end
        end

        def setup_break_callbacks
          on_enabled do
            @interval_countdown.continue
            @duration_countdown.pause
            @countdowns_timeout.start
          end

          on_disabled do
            @interval_countdown.pause
            @duration_countdown.pause
            @countdowns_timeout.stop
          end

          on_activated do
            @interval_countdown.pause
            @duration_countdown.continue
            @counting_timer.reset
            @delayed_timer.reset
          end

          on_finished do |reason, _was_active|
            next if reason == FinishedReason::DISABLED

            @interval_countdown.reset
            @duration_countdown.reset
            @counting_timer.reset
            @delayed_timer.reset
          end
        end

        def warn
          return if @is_warned

          @is_warned = true
          emit_warned
        end

        def unwarn
          return unless @is_warned

          @is_warned = false
          emit_unwarned
        end

        def detected_idle_cb(activity)
          return unless enabled?

          if activity.time_since_active < @fuzzy_seconds
            detected_activity_cb(activity)
            return
          end

          @duration_countdown.advance_time(activity.time_correction.to_i) if activity.time_correction.positive?

          if @state == State::WAITING
            @duration_countdown.continue if @interval_countdown.get_time_elapsed.positive?
            @interval_countdown.pause
          else
            @duration_countdown.continue
          end

          @delayed_timer.freeze
          if @counting_timer.stopped?
            @counting_timer.start
            @counting_timer.start_lap
            lap_time = activity.idle_time
          else
            lap_time = @counting_timer.lap_time
          end

          @counting_callbacks.each { |cb| cb.call(lap_time.to_i, @counting_timer.elapsed.to_i) }
          @countdowns_timeout.run_once
        end

        def detected_activity_cb(activity)
          return unless enabled?

          @counting_timer.freeze
          if @delayed_timer.stopped?
            @delayed_timer.start
            @delayed_timer.start_lap
            lap_time = 0
          else
            lap_time = @delayed_timer.lap_time
          end

          @duration_countdown.pause
          @interval_countdown.continue if @state == State::WAITING

          @delayed_callbacks.each { |cb| cb.call(lap_time.to_i, @delayed_timer.elapsed.to_i) }
          @countdowns_timeout.run_once
        end

        def update_countdowns
          if @duration_countdown.finished?
            @duration_countdown.reset
            finish
          elsif @state == State::WAITING
            if starts_in.zero?
              activate
            elsif starts_in <= @duration
              warn
            else
              unwarn
            end
          elsif @state == State::ACTIVE
            emit_active_changed
          end
        end
      end
    end
  end
end
