# frozen_string_literal: true

require 'dbus'

module BreakTimer
  module Common
    # D-Bus interface for the break timer daemon
    module IBreakTimer
      INTERFACE_NAME = 'org.gnome.BreakTimer'

      # D-Bus interface definition
      INTROSPECT = <<~XML
        <interface name="org.gnome.BreakTimer">
          <method name="GetCurrentActiveBreak">
            <arg name="break_id" type="as" direction="out"/>
          </method>
          <method name="GetBreakIds">
            <arg name="break_ids" type="as" direction="out"/>
          </method>
          <method name="GetStatusMessages">
            <arg name="messages" type="as" direction="out"/>
          </method>
          <method name="ActivateBreak">
            <arg name="break_id" type="s" direction="in"/>
          </method>
        </interface>
      XML

      # Client proxy for connecting to the daemon
      class Client
        def initialize
          @bus = DBus.session_bus
          @service = @bus.service(BreakTimer::Config::DAEMON_APPLICATION_ID)
          @object = @service.object(BreakTimer::Config::DAEMON_OBJECT_PATH)
          @object.introspect
          @interface = @object[INTERFACE_NAME]
        end

        def get_current_active_break
          @interface.GetCurrentActiveBreak.first
        rescue DBus::Error
          []
        end

        def get_break_ids
          @interface.GetBreakIds.first
        rescue DBus::Error
          []
        end

        def get_status_messages
          @interface.GetStatusMessages.first
        rescue DBus::Error
          []
        end

        def activate_break(break_id)
          @interface.ActivateBreak(break_id)
        rescue DBus::Error
          nil
        end

        def connected?
          get_break_ids.any?
        rescue StandardError
          false
        end
      end

      # Server object that implements the D-Bus interface
      class Server < DBus::Object
        def initialize(path, break_manager)
          super(path)
          @break_manager = break_manager
        end

        dbus_interface INTERFACE_NAME do
          dbus_method :GetCurrentActiveBreak, 'out break_id:as' do
            [@break_manager.get_current_active_break]
          end

          dbus_method :GetBreakIds, 'out break_ids:as' do
            [@break_manager.all_break_ids]
          end

          dbus_method :GetStatusMessages, 'out messages:as' do
            [@break_manager.get_status_messages]
          end

          dbus_method :ActivateBreak, 'in break_id:s' do |break_id|
            @break_manager.activate_break(break_id)
          end
        end
      end
    end
  end
end
