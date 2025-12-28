# frozen_string_literal: true

require 'gi'
require 'json'

Gtk = GI.load('Gtk', '4.0')
Gio = GI.load('Gio', '2.0')
GLib = GI.load('GLib')

require_relative '../config'
require_relative '../common/time_unit'
require_relative 'session_status'
require_relative 'activity/mutter_activity_monitor_backend'
require_relative 'activity/activity_monitor'
require_relative 'ui_manager'
require_relative 'break_manager'

module BreakTimer
  module Daemon
    # Main daemon application class
    class Application < Gtk::Application
      APP_NAME = 'GNOME Break Timer'
      DATA_VERSION = 0

      # Keep running for one minute after the last break is disabled
      ACTIVITY_TIMEOUT_MS = 60 * Common::TimeUnit::MILLISECONDS_IN_SECONDS

      # Consider saved state valid if it was created in the last 10 seconds
      SAVE_STATE_EXPIRY_MS = 10 * Common::TimeUnit::MILLISECONDS_IN_SECONDS

      # Update saved state file every five minutes
      SAVE_STATE_INTERVAL_SECONDS = 60 * 5

      def initialize
        super(
          application_id: Config::DAEMON_APPLICATION_ID,
          flags: Gio::ApplicationFlags::FLAGS_NONE
        )

        @cache_path = Config.cache_dir
        @state_saved_time_ms = 0
        @is_activated = false
        @save_state_timeout_id = nil

        signal_connect('startup') { on_startup }
        signal_connect('activate') { on_activate }
        signal_connect('shutdown') { on_shutdown }
      end

      private

      def on_startup
        GLib.set_application_name(APP_NAME)

        setup_actions
        setup_components
        restore_state
        start_save_state_timeout
        @activity_monitor.start
      end

      def on_activate
        return unless @is_activated

        @is_activated = true

        # Open settings app when activated (e.g., from Background Apps in GNOME Shell)
        show_break_info if @break_manager.autostart_version > 1
      end

      def on_shutdown
        save_state
      end

      def setup_actions
        dismiss_action = Gio::SimpleAction.new('dismiss-break', GLib::VariantType.new('s'))
        dismiss_action.signal_connect('activate') do |_action, parameter|
          break_id = parameter.string
          break_type = @break_manager.get_break_type_for_name(break_id)
          break_type&.break_view&.dismiss_break
        end
        add_action(dismiss_action)

        show_info_action = Gio::SimpleAction.new('show-break-info', nil)
        show_info_action.signal_connect('activate') do
          GLib.idle_add(GLib::PRIORITY_HIGH_IDLE) do
            show_break_info
            GLib::SOURCE_REMOVE
          end
        end
        add_action(show_info_action)
      end

      def setup_components
        @session_status = SessionStatus.new
        @session_status.init

        @activity_monitor_backend = Activity::MutterActivityMonitorBackend.new
        @activity_monitor_backend.init

        @activity_monitor = Activity::ActivityMonitor.new(@session_status, @activity_monitor_backend)
        @activity_monitor.init

        @ui_manager = UIManager.new(self, @session_status)
        @ui_manager.init

        @break_manager = BreakManager.new(@ui_manager, @activity_monitor)
        @break_manager.init
      end

      def start_save_state_timeout
        @save_state_timeout_id = GLib.timeout_add_seconds(SAVE_STATE_INTERVAL_SECONDS) do
          save_state
          GLib::SOURCE_CONTINUE
        end
      end

      def get_state_file
        FileUtils.mkdir_p(@cache_path) unless Dir.exist?(@cache_path)
        File.join(@cache_path, "last-state-#{DATA_VERSION}.json")
      end

      def save_state
        now = Common::TimeUnit.get_monotonic_time_ms

        return if now - @state_saved_time_ms < SAVE_STATE_EXPIRY_MS

        @state_saved_time_ms = now

        state = {
          'break_manager' => @break_manager.serialize,
          'activity_monitor_backend' => @activity_monitor_backend.serialize,
          'activity_monitor' => @activity_monitor.serialize
        }

        File.write(get_state_file, JSON.pretty_generate(state))
      rescue StandardError => e
        warn "Error saving state: #{e.message}"
      end

      def restore_state
        state_file = get_state_file
        return unless File.exist?(state_file)

        state = JSON.parse(File.read(state_file))

        @break_manager.deserialize(state['break_manager']) if state['break_manager']
        @activity_monitor_backend.deserialize(state['activity_monitor_backend']) if state['activity_monitor_backend']
        @activity_monitor.deserialize(state['activity_monitor']) if state['activity_monitor']

        @activity_monitor.poll_activity
      rescue StandardError => e
        warn "Error restoring state: #{e.message}"
      end

      def show_break_info
        app_info = Gio::DesktopAppInfo.new("#{Config::SETTINGS_APPLICATION_ID}.desktop")
        app_info&.launch(nil, nil)
      rescue StandardError => e
        warn "Error launching settings application: #{e.message}"
      end
    end
  end
end
