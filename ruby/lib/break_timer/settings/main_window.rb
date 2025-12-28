# frozen_string_literal: true

require 'gi'

Gtk = GI.load('Gtk', '4.0')
Adw = GI.load('Adw', '1')
Gio = GI.load('Gio', '2.0')
GLib = GI.load('GLib')

require_relative '../config'

module BreakTimer
  module Settings
    # Main settings window
    class MainWindow < Adw::ApplicationWindow
      def initialize(application, break_manager)
        super(application: application)

        @break_manager = break_manager
        @skip_tour = break_manager.master_enabled

        setup_window
        setup_header
        setup_content
        setup_signals
      end

      def init
        true
      end

      private

      def setup_window
        set_title('Break Timer')
        set_default_size(850, 400)
      end

      def setup_header
        @header = Adw::HeaderBar.new

        # Master switch
        @master_switch = Gtk::Switch.new
        @master_switch.valign = Gtk::Align::CENTER
        @header.pack_start(@master_switch)

        # Menu button
        @menu_button = Gtk::MenuButton.new
        @menu_button.direction = Gtk::ArrowType::NONE
        setup_app_menu
        @header.pack_end(@menu_button)

        # Settings button
        @settings_button = Gtk::Button.new
        settings_icon = Gtk::Image.new_from_icon_name('alarm-symbolic')
        @settings_button.child = settings_icon
        @settings_button.valign = Gtk::Align::CENTER
        @settings_button.signal_connect('clicked') { on_settings_clicked }
        @header.pack_end(@settings_button)
      end

      def setup_app_menu
        menu = Gio::Menu.new
        menu.append('About', 'app.about')
        menu.append('Quit', 'app.quit')
        @menu_button.menu_model = menu
      end

      def setup_content
        content = Gtk::Box.new(:vertical, 0)
        set_content(content)

        content.append(@header)

        # Permission error banner
        @permission_banner = Adw::Banner.new(
          'Break Timer needs permission to start automatically and run in the background'
        )
        @permission_banner.button_label = 'Open Settings'
        @permission_banner.signal_connect('button-clicked') { open_gnome_settings }
        content.append(@permission_banner)

        # Main stack for different views
        @main_stack = Gtk::Stack.new
        @main_stack.margin_top = 6
        @main_stack.margin_bottom = 6
        @main_stack.transition_duration = 250
        content.append(@main_stack)

        setup_panels
      end

      def setup_panels
        # Welcome panel
        @welcome_panel = create_welcome_panel
        @main_stack.add_named(@welcome_panel, 'welcome_panel')

        # Status panel
        @status_panel = create_status_panel
        @main_stack.add_named(@status_panel, 'status_panel')

        update_visible_panel
      end

      def create_welcome_panel
        box = Gtk::Box.new(:vertical, 12)
        box.margin_start = 24
        box.margin_end = 24
        box.margin_top = 24
        box.margin_bottom = 24
        box.valign = Gtk::Align::CENTER
        box.halign = Gtk::Align::CENTER

        title = Gtk::Label.new
        title.markup = '<span size="xx-large" weight="bold">Welcome to Break Timer</span>'
        box.append(title)

        subtitle = Gtk::Label.new('Break Timer helps you take regular breaks to rest your eyes and body.')
        subtitle.wrap = true
        box.append(subtitle)

        enable_button = Gtk::Button.new_with_label('Enable Break Timer')
        enable_button.add_css_class('suggested-action')
        enable_button.add_css_class('pill')
        enable_button.signal_connect('clicked') do
          @master_switch.active = true
          @skip_tour = true
          update_visible_panel
        end
        box.append(enable_button)

        box
      end

      def create_status_panel
        box = Gtk::Box.new(:vertical, 12)
        box.margin_start = 24
        box.margin_end = 24
        box.margin_top = 24
        box.margin_bottom = 24
        box.valign = Gtk::Align::CENTER
        box.halign = Gtk::Align::CENTER

        @status_title = Gtk::Label.new
        @status_title.markup = '<span size="x-large" weight="bold">Break Timer is running</span>'
        box.append(@status_title)

        @status_label = Gtk::Label.new('Taking regular breaks helps you stay focused and healthy.')
        @status_label.wrap = true
        box.append(@status_label)

        # Break status cards
        breaks_box = Gtk::Box.new(:horizontal, 12)
        breaks_box.halign = Gtk::Align::CENTER
        breaks_box.margin_top = 12

        @microbreak_card = create_break_card('Microbreak', '30 second break every 6 minutes')
        breaks_box.append(@microbreak_card)

        @restbreak_card = create_break_card('Rest Break', '6 minute break every 40 minutes')
        breaks_box.append(@restbreak_card)

        box.append(breaks_box)

        box
      end

      def create_break_card(title, description)
        card = Gtk::Box.new(:vertical, 6)
        card.add_css_class('card')
        card.margin_start = 12
        card.margin_end = 12
        card.margin_top = 12
        card.margin_bottom = 12

        inner_box = Gtk::Box.new(:vertical, 6)
        inner_box.margin_start = 12
        inner_box.margin_end = 12
        inner_box.margin_top = 12
        inner_box.margin_bottom = 12

        title_label = Gtk::Label.new
        title_label.markup = "<b>#{title}</b>"
        inner_box.append(title_label)

        desc_label = Gtk::Label.new(description)
        desc_label.wrap = true
        inner_box.append(desc_label)

        card.append(inner_box)
        card
      end

      def setup_signals
        @break_manager.on_permissions_error_changed do |error|
          @permission_banner.revealed = error != BreakManager::PermissionsError::NONE
        end

        @break_manager.on_foreground_break_changed do
          update_visible_panel
        end

        # Bind master switch to settings
        @master_switch.signal_connect('notify::active') do
          settings = Gio::Settings.new(Config::APPLICATION_ID)
          settings['enabled'] = @master_switch.active?
          update_status_display
        end

        # Initialize switch state
        settings = Gio::Settings.new(Config::APPLICATION_ID)
        @master_switch.active = settings['enabled']
      end

      def update_visible_panel
        if !@skip_tour && !@master_switch.active?
          @main_stack.visible_child_name = 'welcome_panel'
          set_title('Welcome Tour')
        else
          @main_stack.visible_child_name = 'status_panel'
          set_title('Break Timer')
          update_status_display
        end
      end

      def update_status_display
        if @master_switch.active?
          @status_title.markup = '<span size="x-large" weight="bold">Break Timer is running</span>'
          @status_label.text = 'Taking regular breaks helps you stay focused and healthy.'
        else
          @status_title.markup = '<span size="x-large" weight="bold">Break Timer is disabled</span>'
          @status_label.text = 'Enable Break Timer to start taking regular breaks.'
        end
      end

      def on_settings_clicked
        show_settings_dialog
      end

      def show_settings_dialog
        dialog = Adw::PreferencesWindow.new
        dialog.transient_for = self
        dialog.modal = true

        page = Adw::PreferencesPage.new
        page.title = 'Break Settings'
        dialog.add(page)

        # Microbreak settings
        microbreak_group = Adw::PreferencesGroup.new
        microbreak_group.title = 'Microbreak'
        microbreak_group.description = 'Short breaks to rest your eyes'
        page.add(microbreak_group)

        microbreak_settings = Gio::Settings.new("#{Config::APPLICATION_ID}.microbreak")

        interval_row = Adw::SpinRow.new_with_range(60, 3600, 60)
        interval_row.title = 'Break every'
        interval_row.subtitle = 'seconds'
        interval_row.value = microbreak_settings['interval-seconds']
        interval_row.signal_connect('notify::value') do
          microbreak_settings['interval-seconds'] = interval_row.value.to_i
        end
        microbreak_group.add(interval_row)

        duration_row = Adw::SpinRow.new_with_range(10, 300, 5)
        duration_row.title = 'Break duration'
        duration_row.subtitle = 'seconds'
        duration_row.value = microbreak_settings['duration-seconds']
        duration_row.signal_connect('notify::value') do
          microbreak_settings['duration-seconds'] = duration_row.value.to_i
        end
        microbreak_group.add(duration_row)

        # Rest break settings
        restbreak_group = Adw::PreferencesGroup.new
        restbreak_group.title = 'Rest Break'
        restbreak_group.description = 'Longer breaks to move around'
        page.add(restbreak_group)

        restbreak_settings = Gio::Settings.new("#{Config::APPLICATION_ID}.restbreak")

        rest_interval_row = Adw::SpinRow.new_with_range(300, 7200, 60)
        rest_interval_row.title = 'Break every'
        rest_interval_row.subtitle = 'seconds'
        rest_interval_row.value = restbreak_settings['interval-seconds']
        rest_interval_row.signal_connect('notify::value') do
          restbreak_settings['interval-seconds'] = rest_interval_row.value.to_i
        end
        restbreak_group.add(rest_interval_row)

        rest_duration_row = Adw::SpinRow.new_with_range(60, 1800, 60)
        rest_duration_row.title = 'Break duration'
        rest_duration_row.subtitle = 'seconds'
        rest_duration_row.value = restbreak_settings['duration-seconds']
        rest_duration_row.signal_connect('notify::value') do
          restbreak_settings['duration-seconds'] = rest_duration_row.value.to_i
        end
        restbreak_group.add(rest_duration_row)

        dialog.present
      end

      def open_gnome_settings
        app_info = Gio::AppInfo.create_from_commandline(
          'gnome-control-center applications',
          nil,
          Gio::AppInfoCreateFlags::NONE
        )
        app_info&.launch(nil, nil)
      rescue StandardError => e
        warn "Error opening GNOME Settings: #{e.message}"
      end
    end
  end
end
