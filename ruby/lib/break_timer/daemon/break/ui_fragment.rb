# frozen_string_literal: true

module BreakTimer
  module Daemon
    module Break
      # Base class for UI fragments that can request focus
      class UIFragment
        attr_accessor :ui_manager

        def initialize
          @ui_manager = nil
          @has_focus = false
        end

        def request_ui_focus
          return unless @ui_manager

          @ui_manager.request_focus(self)
        end

        def release_ui_focus
          return unless @ui_manager

          @ui_manager.release_focus(self)
        end

        def has_focus?
          @has_focus
        end

        def on_focus_started
          @has_focus = true
          focus_started
        end

        def on_focus_stopped
          @has_focus = false
          focus_stopped
        end

        protected

        # Override in subclasses
        def focus_started; end
        def focus_stopped; end
      end
    end
  end
end
