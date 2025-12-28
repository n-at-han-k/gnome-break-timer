# frozen_string_literal: true

require 'dbus'

module BreakTimer
  module Common
    # Interface for monitoring session status (locked/unlocked)
    module ISessionStatus
      # Session status monitoring via GNOME Screensaver D-Bus interface
      class GnomeScreenSaver
        INTERFACE_NAME = 'org.gnome.ScreenSaver'
        OBJECT_PATH = '/org/gnome/ScreenSaver'

        def initialize
          @bus = DBus.session_bus
          @is_locked = false
          @unlock_callbacks = []

          setup_dbus_connection
        end

        def locked?
          @is_locked
        end

        def lock_screen
          @interface&.Lock
        rescue DBus::Error => e
          warn "Error locking screen: #{e.message}"
        end

        def on_unlocked(&block)
          @unlock_callbacks << block
        end

        private

        def setup_dbus_connection
          @service = @bus.service(INTERFACE_NAME)
          @object = @service.object(OBJECT_PATH)
          @object.introspect
          @interface = @object[INTERFACE_NAME]

          # Get initial state
          @is_locked = @interface.GetActive.first
        rescue DBus::Error => e
          warn "Error connecting to screensaver service: #{e.message}"
          @interface = nil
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
end
