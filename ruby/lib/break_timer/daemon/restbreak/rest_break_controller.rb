# frozen_string_literal: true

require_relative '../timerbreak/timer_break_controller'

module BreakTimer
  module Daemon
    module RestBreak
      # Controller for rest breaks (longer breaks to move around)
      class RestBreakController < TimerBreak::TimerBreakController
        FUZZY_SECONDS = 10

        def initialize(activity_monitor)
          super(activity_monitor, fuzzy_seconds: FUZZY_SECONDS)
        end
      end
    end
  end
end
