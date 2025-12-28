# frozen_string_literal: true

module BreakTimer
  module Daemon
    module Util
      # Manages focus for UI fragments, ensuring only one is visible at a time.
      class SimpleFocusManager
        attr_reader :current_focus

        def initialize
          @current_focus = nil
          @focus_request_callbacks = []
          @focus_release_callbacks = []
        end

        def on_focus_request(&block)
          @focus_request_callbacks << block
        end

        def on_focus_release(&block)
          @focus_release_callbacks << block
        end

        def request_focus(fragment)
          return if @current_focus == fragment

          if @current_focus
            old_focus = @current_focus
            @current_focus = nil
            old_focus.on_focus_stopped if old_focus.respond_to?(:on_focus_stopped)
            @focus_release_callbacks.each { |cb| cb.call(old_focus) }
          end

          @current_focus = fragment
          fragment.on_focus_started if fragment.respond_to?(:on_focus_started)
          @focus_request_callbacks.each { |cb| cb.call(fragment) }
        end

        def release_focus(fragment)
          return unless @current_focus == fragment

          @current_focus = nil
          fragment.on_focus_stopped if fragment.respond_to?(:on_focus_stopped)
          @focus_release_callbacks.each { |cb| cb.call(fragment) }
        end

        def has_focus?(fragment)
          @current_focus == fragment
        end
      end
    end
  end
end
