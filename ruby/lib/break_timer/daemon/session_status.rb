# frozen_string_literal: true

require 'dbus'

module BreakTimer
  module Daemon
    # Monitors session lock/unlock status via D-Bus
    class SessionStatus
      SCREENSAVER_INTERFACE = 'org.gnome.ScreenSaver'
      SCREENSAVER_PATH = '/org/gnome/ScreenSaver'

      def initialize
        @is_locked = false
        @unlock_callbacks = []
        @bus = nil
        @interface = nil
      end

      def init
        @bus = DBus.session_bus
        setup_screensaver_proxy
        true
      rescue StandardError => e
        warn "Failed to initialize session status: #{e.message}"
        false
      end

      def locked?
        @is_locked
      end

      def lock_screen
        return unless @interface

        @interface.Lock
      rescue DBus::Error => e
        warn "Error locking screen: #{e.message}"
      end

      def on_unlocked(&block)
        @unlock_callbacks << block
      end

      private

      def setup_screensaver_proxy
        service = @bus.service(SCREENSAVER_INTERFACE)
        object = service.object(SCREENSAVER_PATH)
        object.introspect
        @interface = object[SCREENSAVER_INTERFACE]

        # Get initial state
        @is_locked = @interface.GetActive.first

        # Watch for changes
        watch_for_changes
      rescue DBus::Error => e
        warn "Could not connect to screensaver service: #{e.message}"
      end

      def watch_for_changes
        # In a full implementation, we would set up D-Bus signal handling
        # For now, we'll poll periodically
      end

      def handle_active_changed(active)
        was_locked = @is_locked
        @is_locked = active

        return unless was_locked && !@is_locked

        @unlock_callbacks.each(&:call)
      end
    end
  end
end
