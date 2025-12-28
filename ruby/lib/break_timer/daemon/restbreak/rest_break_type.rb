# frozen_string_literal: true

require 'gi'

Gio = GI.load('Gio', '2.0')

require_relative '../timerbreak/timer_break_type'
require_relative 'rest_break_controller'
require_relative 'rest_break_view'
require_relative '../../config'

module BreakTimer
  module Daemon
    module RestBreak
      # Type definition for rest breaks
      class RestBreakType < TimerBreak::TimerBreakType
        DEFAULT_INTERVAL = 2400  # 40 minutes
        DEFAULT_DURATION = 360   # 6 minutes

        attr_accessor :lock_screen

        def initialize(activity_monitor, ui_manager)
          controller = RestBreakController.new(activity_monitor)
          view = RestBreakView.new(controller, ui_manager)

          super('restbreak', controller, view)

          @lock_screen = false
          setup_settings(controller)
        end

        private

        def setup_settings(controller)
          settings = Gio::Settings.new("#{Config::APPLICATION_ID}.restbreak")

          controller.interval = settings['interval-seconds'] || DEFAULT_INTERVAL
          controller.duration = settings['duration-seconds'] || DEFAULT_DURATION
          @lock_screen = settings['lock-screen'] || false

          settings.signal_connect('changed::interval-seconds') do
            controller.interval = settings['interval-seconds']
          end

          settings.signal_connect('changed::duration-seconds') do
            controller.duration = settings['duration-seconds']
          end

          settings.signal_connect('changed::lock-screen') do
            @lock_screen = settings['lock-screen']
          end
        rescue StandardError => e
          warn "Error loading restbreak settings: #{e.message}"
          controller.interval = DEFAULT_INTERVAL
          controller.duration = DEFAULT_DURATION
        end
      end
    end
  end
end
