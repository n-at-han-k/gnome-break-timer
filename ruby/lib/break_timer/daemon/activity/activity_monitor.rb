# frozen_string_literal: true

require_relative '../util/pausable_timeout'
require_relative '../../common/time_unit'

module BreakTimer
  module Daemon
    module Activity
      # Monitors user activity and emits signals for idle/active state changes
      class ActivityMonitor
        SLEEP_TIME_CORRECTION_THRESHOLD = 10

        attr_reader :last_activity

        def initialize(session_status, backend)
          @session_status = session_status
          @backend = backend

          @poll_activity_timeout = Util::PausableTimeout.new(1) { |_timeout, _delta| poll_activity }
          @session_status.on_unlocked { handle_unlock }

          @last_activity = UserActivity.new
          @last_active_timestamp = 0

          @idle_callbacks = []
          @activity_callbacks = []
        end

        def init
          true
        end

        def serialize
          {
            'last_active_timestamp' => @last_active_timestamp,
            'last_activity' => @last_activity.serialize
          }
        end

        def deserialize(data)
          @last_active_timestamp = data['last_active_timestamp'] || 0
          @last_activity = UserActivity.deserialize(data['last_activity'])
        end

        def start
          @poll_activity_timeout.start
        end

        def stop
          @poll_activity_timeout.stop
        end

        def on_detected_idle(&block)
          @idle_callbacks << block
        end

        def on_detected_activity(&block)
          @activity_callbacks << block
        end

        def poll_activity
          activity = collect_activity
          add_activity(activity)
        end

        private

        def handle_unlock
          activity = UserActivity.new(
            type: ActivityType::UNLOCK,
            idle_time: 0,
            time_correction: 0
          )
          add_activity(activity)
        end

        def add_activity(activity)
          @last_activity = activity
          if activity.active?
            @last_active_timestamp = Common::TimeUnit.get_real_time_seconds
            @activity_callbacks.each { |cb| cb.call(activity) }
          else
            @idle_callbacks.each { |cb| cb.call(activity) }
          end
        end

        def collect_activity
          sleep_time = @backend.pop_sleep_time
          idle_time = @backend.get_idle_seconds
          time_since_active = Common::TimeUnit.get_real_time_seconds - @last_active_timestamp

          activity = if sleep_time > SLEEP_TIME_CORRECTION_THRESHOLD
                       UserActivity.new(
                         type: ActivityType::SLEEP,
                         idle_time: 0,
                         time_correction: sleep_time
                       )
                     elsif @session_status.locked?
                       UserActivity.new(
                         type: ActivityType::LOCKED,
                         idle_time: idle_time,
                         time_correction: 0
                       )
                     elsif idle_time.zero? || idle_time < @last_activity.idle_time
                       UserActivity.new(
                         type: ActivityType::INPUT,
                         idle_time: idle_time,
                         time_correction: 0
                       )
                     else
                       UserActivity.new(
                         type: ActivityType::NONE,
                         idle_time: idle_time,
                         time_correction: 0
                       )
                     end

          activity.time_since_active = time_since_active
          activity
        end
      end
    end
  end
end
