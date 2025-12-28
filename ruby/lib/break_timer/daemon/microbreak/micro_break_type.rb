# frozen_string_literal: true

require 'gi'

Gio = GI.load('Gio', '2.0')

require_relative '../timerbreak/timer_break_type'
require_relative 'micro_break_controller'
require_relative 'micro_break_view'
require_relative '../../config'

module BreakTimer
  module Daemon
    module MicroBreak
      # Type definition for micro breaks
      class MicroBreakType < TimerBreak::TimerBreakType
        DEFAULT_INTERVAL = 360  # 6 minutes
        DEFAULT_DURATION = 30   # 30 seconds

        def initialize(activity_monitor, ui_manager)
          controller = MicroBreakController.new(activity_monitor)
          view = MicroBreakView.new(controller, ui_manager)

          super('microbreak', controller, view)

          setup_settings(controller)
        end

        private

        def setup_settings(controller)
          settings = Gio::Settings.new("#{Config::APPLICATION_ID}.microbreak")

          controller.interval = settings['interval-seconds'] || DEFAULT_INTERVAL
          controller.duration = settings['duration-seconds'] || DEFAULT_DURATION

          settings.signal_connect('changed::interval-seconds') do
            controller.interval = settings['interval-seconds']
          end

          settings.signal_connect('changed::duration-seconds') do
            controller.duration = settings['duration-seconds']
          end
        rescue StandardError => e
          warn "Error loading microbreak settings: #{e.message}"
          controller.interval = DEFAULT_INTERVAL
          controller.duration = DEFAULT_DURATION
        end
      end
    end
  end
end
