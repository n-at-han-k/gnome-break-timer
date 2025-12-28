# frozen_string_literal: true

require_relative '../timerbreak/timer_break_view'
require_relative '../../common/natural_time'

module BreakTimer
  module Daemon
    module RestBreak
      # View for rest breaks
      class RestBreakView < TimerBreak::TimerBreakView
        NOTIFICATION_ID = 'restbreak'

        def initialize(break_controller, ui_manager)
          super

          setup_callbacks
        end

        def focus_priority
          FOCUS_PRIORITY_HIGH
        end

        def get_status_message
          if @break_controller.active?
            seconds = @break_controller.time_remaining
            label, _value = Common::NaturalTime.instance.get_countdown_for_seconds_with_start(
              seconds, @break_controller.duration
            )
            "Rest break: #{label} remaining"
          else
            super
          end
        end

        private

        def setup_callbacks
          on_focused_and_activated do
            show_break_notification
          end

          @break_controller.on_active_changed do
            update_break_notification if has_focus?
          end

          @break_controller.on_finished do |reason, was_active|
            if was_active && reason == Break::BreakController::FinishedReason::SATISFIED
              show_finished_notification
            end
          end
        end

        def show_break_notification
          return unless @ui_manager

          seconds = @break_controller.time_remaining
          label, _value = Common::NaturalTime.instance.get_countdown_for_seconds_with_start(
            seconds, @break_controller.duration
          )

          notification = create_notification(
            'Time for a break',
            "It's time to take a break and move around. #{label} remaining."
          )
          @ui_manager.show_notification(NOTIFICATION_ID, notification)
          @ui_manager.play_sound_from_id('complete')
        end

        def update_break_notification
          show_break_notification
        end

        def show_finished_notification
          return unless @ui_manager

          notification = create_notification(
            'Break finished',
            'Great job taking a break! You can get back to work now.'
          )
          @ui_manager.show_transient_notification(NOTIFICATION_ID, notification)
        end

        def create_notification(title, body)
          notification = Gio::Notification.new(title)
          notification.body = body
          notification.priority = :urgent
          notification.add_button('Skip', "app.dismiss-break::#{NOTIFICATION_ID}")
          notification.add_button('Settings', 'app.show-break-info')
          notification
        end
      end
    end
  end
end
