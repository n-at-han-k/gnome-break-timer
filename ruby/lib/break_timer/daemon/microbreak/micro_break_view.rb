# frozen_string_literal: true

require_relative '../timerbreak/timer_break_view'
require_relative '../../common/natural_time'

module BreakTimer
  module Daemon
    module MicroBreak
      # View for micro breaks
      class MicroBreakView < TimerBreak::TimerBreakView
        NOTIFICATION_ID = 'microbreak'

        def initialize(break_controller, ui_manager)
          super

          setup_callbacks
        end

        def focus_priority
          FOCUS_PRIORITY_LOW
        end

        def get_status_message
          if @break_controller.active?
            seconds = @break_controller.time_remaining
            label, _value = Common::NaturalTime.instance.get_countdown_for_seconds_with_start(
              seconds, @break_controller.duration
            )
            "Microbreak: #{label} remaining"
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
            'Time for a micro break',
            "Take a moment to rest your eyes. #{label} remaining."
          )
          @ui_manager.show_notification(NOTIFICATION_ID, notification)
        end

        def update_break_notification
          show_break_notification
        end

        def show_finished_notification
          return unless @ui_manager

          notification = create_notification(
            'Micro break finished',
            'Good job! Your micro break is complete.'
          )
          @ui_manager.show_transient_notification(NOTIFICATION_ID, notification)
        end

        def create_notification(title, body)
          notification = Gio::Notification.new(title)
          notification.body = body
          notification.priority = :high
          notification.add_button('Skip', "app.dismiss-break::#{NOTIFICATION_ID}")
          notification
        end
      end
    end
  end
end
