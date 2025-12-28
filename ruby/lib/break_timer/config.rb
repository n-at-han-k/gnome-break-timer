# frozen_string_literal: true

module BreakTimer
  module Config
    APPLICATION_ID = 'org.gnome.BreakTimer'
    DAEMON_APPLICATION_ID = "#{APPLICATION_ID}.Daemon"
    SETTINGS_APPLICATION_ID = "#{APPLICATION_ID}.Settings"

    DAEMON_OBJECT_PATH = '/org/gnome/BreakTimer'

    BUILD_PROFILE = ENV.fetch('BREAK_TIMER_BUILD_PROFILE', 'default')

    # Get the data directory for resources
    def self.data_dir
      ENV.fetch('BREAK_TIMER_DATA_DIR', '/usr/share/gnome-break-timer')
    end

    # Get the cache directory for state files
    def self.cache_dir
      File.join(ENV.fetch('XDG_CACHE_HOME', File.join(Dir.home, '.cache')), 'gnome-break-timer')
    end
  end
end
