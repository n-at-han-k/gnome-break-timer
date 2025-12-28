# frozen_string_literal: true

module BreakTimer
  module Daemon
    module Break
      # Base class for break types
      class BreakType
        attr_reader :id, :break_controller, :break_view

        def initialize(id, break_controller, break_view)
          @id = id
          @break_controller = break_controller
          @break_view = break_view
        end

        def init
          true
        end
      end
    end
  end
end
