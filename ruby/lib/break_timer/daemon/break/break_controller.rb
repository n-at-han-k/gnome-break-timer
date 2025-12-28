# frozen_string_literal: true

require_relative '../../common/time_unit'

module BreakTimer
  module Daemon
    module Break
      # Base class for a break's activity tracking functionality.
      # A break can be started or stopped, and once started it will be
      # activated and finished either manually or autonomously based on
      # user activity.
      class BreakController
        module State
          DISABLED = 0
          WAITING = 1
          ACTIVE = 2
        end

        module FinishedReason
          DISABLED = 0
          SKIPPED = 1
          SATISFIED = 2
        end

        attr_reader :state

        def initialize
          @state = State::DISABLED
          @activate_timestamp = nil

          @enabled_callbacks = []
          @disabled_callbacks = []
          @warned_callbacks = []
          @unwarned_callbacks = []
          @activated_callbacks = []
          @finished_callbacks = []
          @active_changed_callbacks = []
        end

        # Signal callbacks
        def on_enabled(&block)
          @enabled_callbacks << block
        end

        def on_disabled(&block)
          @disabled_callbacks << block
        end

        def on_warned(&block)
          @warned_callbacks << block
        end

        def on_unwarned(&block)
          @unwarned_callbacks << block
        end

        def on_activated(&block)
          @activated_callbacks << block
        end

        def on_finished(&block)
          @finished_callbacks << block
        end

        def on_active_changed(&block)
          @active_changed_callbacks << block
        end

        def serialize
          {
            'state' => @state,
            'activate_timestamp' => @activate_timestamp
          }
        end

        def deserialize(data)
          @activate_timestamp = data['activate_timestamp']
        end

        def set_enabled(enable)
          if enable && !enabled?
            @state = State::WAITING
            @enabled_callbacks.each(&:call)
          elsif !enable && enabled?
            was_active = @state == State::ACTIVE
            @state = State::DISABLED
            @finished_callbacks.each { |cb| cb.call(FinishedReason::DISABLED, was_active) }
            @disabled_callbacks.each(&:call)
          end
        end

        def enabled?
          @state != State::DISABLED
        end

        def active?
          @state == State::ACTIVE
        end

        def seconds_since_start
          return 0 unless @activate_timestamp

          Common::TimeUnit.get_real_time_seconds - @activate_timestamp
        end

        def activate
          return unless @state < State::ACTIVE

          @activate_timestamp ||= Common::TimeUnit.get_real_time_seconds
          @state = State::ACTIVE
          @activated_callbacks.each(&:call)
        end

        def finish
          was_active = active?
          @state = State::WAITING
          @activate_timestamp = nil
          @finished_callbacks.each { |cb| cb.call(FinishedReason::SATISFIED, was_active) }
        end

        def skip(forget_start: false)
          return if @state == State::DISABLED

          was_active = active?
          @state = State::WAITING
          @activate_timestamp = nil if forget_start
          @finished_callbacks.each { |cb| cb.call(FinishedReason::SKIPPED, was_active) }
        end

        protected

        def emit_warned
          @warned_callbacks.each(&:call)
        end

        def emit_unwarned
          @unwarned_callbacks.each(&:call)
        end

        def emit_active_changed
          @active_changed_callbacks.each(&:call)
        end
      end
    end
  end
end
