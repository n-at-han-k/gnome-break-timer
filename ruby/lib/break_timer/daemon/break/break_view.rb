# frozen_string_literal: true

require_relative 'ui_fragment'

module BreakTimer
  module Daemon
    module Break
      # Base class for break UI representation
      class BreakView < UIFragment
        attr_reader :break_controller

        def initialize(break_controller, ui_manager)
          super()
          @break_controller = break_controller
          @ui_manager = ui_manager

          @focused_and_activated_callbacks = []
          @lost_ui_focus_callbacks = []

          setup_controller_callbacks
        end

        def on_focused_and_activated(&block)
          @focused_and_activated_callbacks << block
        end

        def on_lost_ui_focus(&block)
          @lost_ui_focus_callbacks << block
        end

        # Override in subclasses
        def get_status_message
          nil
        end

        def dismiss_break
          @break_controller.skip
        end

        def reset_ui
          # Override in subclasses
        end

        # Focus priority for determining which break view should be shown
        def focus_priority
          0
        end

        def has_higher_focus_priority?(other)
          focus_priority > other.focus_priority
        end

        protected

        def focus_started
          @focused_and_activated_callbacks.each(&:call) if @break_controller.active?
        end

        def focus_stopped
          @lost_ui_focus_callbacks.each(&:call)
        end

        private

        def setup_controller_callbacks
          @break_controller.on_enabled do
            reset_ui
            @ui_manager.add_break(self)
          end

          @break_controller.on_disabled do
            reset_ui
            @ui_manager.remove_break(self)
          end

          @break_controller.on_warned do
            request_ui_focus
          end

          @break_controller.on_unwarned do
            release_ui_focus
          end

          @break_controller.on_activated do
            request_ui_focus
          end

          @break_controller.on_finished do |_reason, _was_active|
            release_ui_focus
          end
        end
      end
    end
  end
end
