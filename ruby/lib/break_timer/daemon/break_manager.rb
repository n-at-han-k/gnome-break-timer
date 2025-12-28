# frozen_string_literal: true

require 'gi'
require 'dbus'
require 'json'

Gio = GI.load('Gio', '2.0')

require_relative '../config'
require_relative '../common/i_break_timer'
require_relative 'microbreak/micro_break_type'
require_relative 'restbreak/rest_break_type'

module BreakTimer
  module Daemon
    # Orchestrates all breaks, manages settings and serialization
    class BreakManager
      BACKGROUND_STATUS_UPDATE_INTERVAL_SECONDS = 5

      attr_accessor :autostart_version, :master_enabled, :selected_break_ids

      def initialize(ui_manager, activity_monitor)
        @ui_manager = ui_manager
        @activity_monitor = activity_monitor

        @breaks = {}
        @breaks['microbreak'] = MicroBreak::MicroBreakType.new(activity_monitor, ui_manager)
        @breaks['restbreak'] = RestBreak::RestBreakType.new(activity_monitor, ui_manager)

        @dbus_connection = nil
        @background_portal = nil
        @background_status_update_timeout_id = nil
        @background_status_message = ''

        setup_settings
      end

      def init
        @dbus_connection = DBus.session_bus

        # Register D-Bus object
        dbus_service = @dbus_connection.request_service(Config::DAEMON_APPLICATION_ID)
        dbus_object = Common::IBreakTimer::Server.new(Config::DAEMON_OBJECT_PATH, self)
        dbus_service.export(dbus_object)

        # Initialize all breaks
        @breaks.each_value(&:init)

        # Check if running in Flatpak
        setup_background_portal if in_flatpak?

        true
      rescue StandardError => e
        warn "Error initializing break manager: #{e.message}"
        false
      end

      def serialize
        data = {}
        @breaks.each do |id, break_type|
          data[id] = break_type.break_controller.serialize
        end
        data
      end

      def deserialize(data)
        @breaks.each do |id, break_type|
          break_type.break_controller.deserialize(data[id]) if data[id]
        end
      end

      def all_break_ids
        @breaks.keys
      end

      def all_breaks
        @breaks.values
      end

      def get_break_type_for_name(name)
        @breaks[name]
      end

      def get_current_active_break
        active = @breaks.values.find { |b| b.break_controller.active? }
        active ? [active.id] : []
      end

      def get_status_messages
        @breaks.values.map do |break_type|
          break_type.break_view.get_status_message || ''
        end
      end

      def activate_break(break_id)
        break_type = @breaks[break_id]
        break_type&.break_controller&.activate
      end

      private

      def setup_settings
        @settings = Gio::Settings.new(Config::APPLICATION_ID)

        @autostart_version = @settings['autostart-version'] || 0
        @master_enabled = @settings['enabled'] || false
        @selected_break_ids = @settings['selected-breaks'] || %w[microbreak restbreak]

        @settings.signal_connect('changed::enabled') do
          @master_enabled = @settings['enabled']
          update_enabled_breaks
        end

        @settings.signal_connect('changed::selected-breaks') do
          @selected_break_ids = @settings['selected-breaks']
          update_enabled_breaks
        end

        update_enabled_breaks
      rescue StandardError => e
        warn "Error setting up GSettings: #{e.message}"
        @master_enabled = true
        @selected_break_ids = %w[microbreak restbreak]
        update_enabled_breaks
      end

      def update_enabled_breaks
        @breaks.each do |id, break_type|
          is_enabled = @master_enabled && @selected_break_ids.include?(id)
          break_type.break_controller.set_enabled(is_enabled)
        end
      end

      def in_flatpak?
        flatpak_info = File.join(
          ENV.fetch('XDG_RUNTIME_DIR', '/run/user/1000'),
          'flatpak-info'
        )
        File.exist?(flatpak_info)
      end

      def setup_background_portal
        # Set up background status updates for Flatpak portal
        @background_status_update_timeout_id = GLib.timeout_add_seconds(
          BACKGROUND_STATUS_UPDATE_INTERVAL_SECONDS
        ) do
          update_background_status
          GLib::SOURCE_CONTINUE
        end
      end

      def update_background_status
        message = get_next_break_message || ''
        set_background_status_message(message)
      end

      def get_next_break_message
        next_break_view = nil

        @breaks.each_value do |break_type|
          next unless break_type.break_controller.enabled?

          if next_break_view.nil?
            next_break_view = break_type.break_view
          elsif break_type.break_view.has_higher_focus_priority?(next_break_view)
            next_break_view = break_type.break_view
          end
        end

        next_break_view&.get_status_message
      end

      def set_background_status_message(message)
        return unless @background_portal
        return if @background_status_message == message

        @background_status_message = message
        # Would call portal.SetStatus here
      end
    end
  end
end
