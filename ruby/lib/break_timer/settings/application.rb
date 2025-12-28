# frozen_string_literal: true

require 'gi'

Gtk = GI.load('Gtk', '4.0')
Adw = GI.load('Adw', '1')
Gio = GI.load('Gio', '2.0')
GLib = GI.load('GLib')

require_relative '../config'
require_relative '../version'
require_relative 'break_manager'
require_relative 'main_window'

module BreakTimer
  module Settings
    # Main settings application
    class Application < Adw::Application
      def initialize
        super(
          application_id: Config::SETTINGS_APPLICATION_ID,
          flags: Gio::ApplicationFlags::FLAGS_NONE
        )

        @break_manager = nil
        @main_window = nil
        @initial_focus = true

        signal_connect('startup') { on_startup }
        signal_connect('activate') { on_activate }
      end

      private

      def on_startup
        Gtk::Window.set_default_icon_name(Config::SETTINGS_APPLICATION_ID)

        setup_actions

        @break_manager = BreakManager.new
        @break_manager.init

        @main_window = MainWindow.new(self, @break_manager)
        @main_window.init

        @main_window.add_css_class('devel') if Config::BUILD_PROFILE == 'development'

        @main_window.signal_connect('notify::is-active') do
          on_main_window_active_changed
        end
      end

      def on_activate
        if @break_manager.working?
          @main_window.present
        else
          delayed_start
        end
      end

      def setup_actions
        about_action = Gio::SimpleAction.new('about', nil)
        about_action.signal_connect('activate') { show_about_dialog }
        add_action(about_action)

        quit_action = Gio::SimpleAction.new('quit', nil)
        quit_action.signal_connect('activate') { quit }
        add_action(quit_action)

        set_accels_for_action('app.quit', ['<Primary>q'])
      end

      def delayed_start
        @break_manager.on_break_status_available do
          delayed_start_cb
        end

        GLib.timeout_add(500) do
          delayed_start_cb
          GLib::SOURCE_REMOVE
        end
      end

      def delayed_start_cb
        @main_window.present unless @main_window.visible?
      end

      def on_main_window_active_changed
        return unless @main_window.is_active

        if @initial_focus && @break_manager.master_enabled
          @initial_focus = false
          GLib.timeout_add(500) do
            @break_manager.refresh_permissions
            GLib::SOURCE_REMOVE
          end
        elsif @break_manager.permissions_error != BreakManager::PermissionsError::NONE
          @break_manager.refresh_permissions
        end
      end

      def show_about_dialog
        dialog = Adw::AboutWindow.new
        dialog.transient_for = @main_window
        dialog.application_name = 'Break Timer'
        dialog.application_icon = Config::APPLICATION_ID
        dialog.version = VERSION
        dialog.developers = [
          'Dylan McCall <dylan@dylanmccall.ca>',
          'Jasper St. Pierre <jstpierre@mecheye.net>'
        ]
        dialog.designers = ['Allan Day <aday@gnome.org>']
        dialog.copyright = '© 2020-2024 Dylan McCall'
        dialog.license_type = Gtk::License::GPL_3_0
        dialog.website = 'https://wiki.gnome.org/Apps/BreakTimer'
        dialog.issue_url = 'https://gitlab.gnome.org/GNOME/gnome-break-timer/-/issues'

        dialog.present
      end
    end
  end
end
