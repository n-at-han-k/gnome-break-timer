# frozen_string_literal: true

require_relative '../break/break_type'

module BreakTimer
  module Daemon
    module TimerBreak
      # Base type for timer-based breaks
      class TimerBreakType < Break::BreakType
        def initialize(id, break_controller, break_view)
          super
        end
      end
    end
  end
end
