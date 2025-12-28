# frozen_string_literal: true

require_relative '../break/break_view'
require_relative '../../common/natural_time'

module BreakTimer
  module Daemon
    module TimerBreak
      # Base view for timer-based breaks
      class TimerBreakView < Break::BreakView
        FOCUS_PRIORITY_LOW = 0
        FOCUS_PRIORITY_HIGH = 100

        def initialize(break_controller, ui_manager)
          super
        end

        def get_status_message
          seconds = @break_controller.starts_in
          return nil if seconds <= 0

          label, _value = Common::NaturalTime.instance.get_countdown_for_seconds(seconds)
          "Break in #{label}"
        end
      end
    end
  end
end
