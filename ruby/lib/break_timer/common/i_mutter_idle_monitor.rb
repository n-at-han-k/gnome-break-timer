# frozen_string_literal: true

require 'dbus'

module BreakTimer
  module Common
    # Interface for monitoring user idle time via Mutter
    module IMutterIdleMonitor
      INTERFACE_NAME = 'org.gnome.Mutter.IdleMonitor'
      OBJECT_PATH = '/org/gnome/Mutter/IdleMonitor/Core'

      class Client
        def initialize
          @bus = DBus.session_bus
          setup_dbus_connection
        end

        def get_idletime
          return 0 unless @interface

          # GetIdletime returns milliseconds
          @interface.GetIdletime.first
        rescue DBus::Error => e
          warn "Error getting idle time: #{e.message}"
          0
        end

        def get_idle_seconds
          get_idletime / 1000
        end

        private

        def setup_dbus_connection
          @service = @bus.service('org.gnome.Mutter.IdleMonitor')
          @object = @service.object(OBJECT_PATH)
          @object.introspect
          @interface = @object[INTERFACE_NAME]
        rescue DBus::Error => e
          warn "Error connecting to Mutter IdleMonitor: #{e.message}"
          @interface = nil
        end
      end
    end
  end
end
