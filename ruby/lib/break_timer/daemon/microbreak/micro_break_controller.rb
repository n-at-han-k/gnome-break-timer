# frozen_string_literal: true

require_relative '../timerbreak/timer_break_controller'

module BreakTimer
  module Daemon
    module MicroBreak
      # Controller for micro breaks (short breaks for eyes/wrists)
      class MicroBreakController < TimerBreak::TimerBreakController
        def initialize(activity_monitor)
          super(activity_monitor, fuzzy_seconds: 0)
        end
      end
    end
  end
end
