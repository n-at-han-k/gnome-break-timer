# frozen_string_literal: true

module BreakTimer
  module Common
    # Natural time formatting for user-friendly time display
    class NaturalTime
      TimeFormat = Struct.new(:seconds, :format_proc) do
        def format_seconds(seconds)
          value = seconds / self.seconds
          [format_proc.call(value), value]
        end
      end

      def initialize
        @units = [
          TimeFormat.new(1, ->(time) { time == 1 ? "#{time} second" : "#{time} seconds" }),
          TimeFormat.new(60, ->(time) { time == 1 ? "#{time} minute" : "#{time} minutes" }),
          TimeFormat.new(3600, ->(time) { time == 1 ? "#{time} hour" : "#{time} hours" })
        ]
      end

      # Singleton instance
      def self.instance
        @instance ||= new
      end

      # Get a natural label for the given time in seconds.
      # Converts seconds to a unit that will represent the time as accurately
      # as possible, favouring precision over unit selection.
      def get_label_for_seconds(seconds)
        label_unit = @units[0]
        @units.each do |unit|
          if (seconds % unit.seconds).zero?
            label_unit = unit
            break if seconds.zero?
          end
        end
        label_unit.format_seconds(seconds)
      end

      # Get a natural label for the given time in seconds.
      # Converts seconds to a unit that will represent the time as cleanly
      # as possible, favouring the simplest possible unit over precision.
      def get_simplest_label_for_seconds(seconds)
        label_unit = @units[0]
        @units.each do |unit|
          label_unit = unit if seconds >= unit.seconds
        end
        label_unit.format_seconds(seconds)
      end

      # Get a natural label for the given time in seconds, in an imprecise
      # format intended for a countdown.
      def get_countdown_for_seconds(seconds)
        seconds_softened = soften_seconds_for_countdown(seconds)
        get_simplest_label_for_seconds(seconds_softened)
      end

      # Get a natural label for the given time in seconds, in an imprecise
      # format intended for a countdown.
      # When the remaining time is near the given start time, the start time
      # is shown instead, without being softened.
      def get_countdown_for_seconds_with_start(seconds, start)
        seconds_softened = soften_seconds_for_countdown(seconds)
        seconds_softened = start if seconds_softened > start
        get_simplest_label_for_seconds(seconds_softened)
      end

      private

      def soften_seconds_for_countdown(seconds)
        interval = if seconds <= 10
                     1
                   elsif seconds <= 60
                     10
                   else
                     60
                   end
        time_softened = ((seconds - 1) / interval) + 1
        time_softened * interval
      end
    end
  end
end
