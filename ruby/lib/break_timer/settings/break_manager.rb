# frozen_string_literal: true

require 'gi'

Gio = GI.load('Gio', '2.0')
GLib = GI.load('GLib')

require_relative '../config'
require_relative '../common/i_break_timer'

module BreakTimer
  module Settings
    # D-Bus client for communicating with the break daemon
    class BreakManager
      module PermissionsError
        NONE = 0
        AUTOSTART = 1
        BACKGROUND = 2
      end

      attr_reader :master_enabled, :selected_break_ids, :permissions_error, :foreground_break

      def initialize
        @master_enabled = false
        @selected_break_ids = []
        @permissions_error = PermissionsError::NONE
        @foreground_break = nil

        @break_status_available_callbacks = []
        @permissions_error_callbacks = []
        @foreground_break_callbacks = []

        @breaks = {}
        @dbus_client = nil
        @settings = nil
        @status_poll_timeout_id = nil
      end

      def init
        setup_settings
        setup_dbus_client
        start_status_polling
        true
      rescue StandardError => e
        warn "Error initializing settings break manager: #{e.message}"
        false
      end

      def on_break_status_available(&block)
        @break_status_available_callbacks << block
      end

      def on_permissions_error_changed(&block)
        @permissions_error_callbacks << block
      end

      def on_foreground_break_changed(&block)
        @foreground_break_callbacks << block
      end

      def working?
        @dbus_client&.connected? || false
      end

      def all_breaks
        @breaks.values
      end

      def refresh_permissions
        # Check if we have necessary permissions
        # This is simplified - real implementation would check XDG portals
        @permissions_error = PermissionsError::NONE
        @permissions_error_callbacks.each { |cb| cb.call(@permissions_error) }
      end

      private

      def setup_settings
        @settings = Gio::Settings.new(Config::APPLICATION_ID)

        @master_enabled = @settings['enabled'] || false
        @selected_break_ids = @settings['selected-breaks'] || %w[microbreak restbreak]

        @settings.signal_connect('changed::enabled') do
          @master_enabled = @settings['enabled']
        end

        @settings.signal_connect('changed::selected-breaks') do
          @selected_break_ids = @settings['selected-breaks']
        end
      rescue StandardError => e
        warn "Error setting up settings: #{e.message}"
        @master_enabled = false
        @selected_break_ids = %w[microbreak restbreak]
      end

      def setup_dbus_client
        @dbus_client = Common::IBreakTimer::Client.new
      rescue StandardError => e
        warn "Error setting up D-Bus client: #{e.message}"
      end

      def start_status_polling
        poll_status

        @status_poll_timeout_id = GLib.timeout_add_seconds(1) do
          poll_status
          GLib::SOURCE_CONTINUE
        end
      end

      def poll_status
        return unless @dbus_client

        break_ids = @dbus_client.get_break_ids
        active_break = @dbus_client.get_current_active_break.first

        update_foreground_break(active_break)

        @break_status_available_callbacks.each(&:call) if break_ids.any?
      rescue StandardError
        # Daemon may not be running
      end

      def update_foreground_break(active_break_id)
        old_foreground = @foreground_break
        @foreground_break = active_break_id

        return if old_foreground == @foreground_break

        @foreground_break_callbacks.each { |cb| cb.call(@foreground_break) }
      end
    end
  end
end
