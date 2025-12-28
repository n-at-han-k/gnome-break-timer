# frozen_string_literal: true

module BreakTimer
  module Daemon
    module Activity
      # Types of user activity detected
      module ActivityType
        NONE = 0
        INPUT = 1
        UNLOCK = 2
        SLEEP = 3
        LOCKED = 4
      end

      # Data structure for user activity information
      class UserActivity
        attr_accessor :type, :idle_time, :time_correction, :time_since_active

        def initialize(type: ActivityType::NONE, idle_time: 0, time_correction: 0, time_since_active: 0)
          @type = type
          @idle_time = idle_time
          @time_correction = time_correction
          @time_since_active = time_since_active
        end

        def active?
          @type == ActivityType::INPUT || @type == ActivityType::UNLOCK
        end

        def serialize
          {
            'type' => @type,
            'idle_time' => @idle_time,
            'time_correction' => @time_correction,
            'time_since_active' => @time_since_active
          }
        end

        def self.deserialize(data)
          return new if data.nil?

          new(
            type: data['type'] || ActivityType::NONE,
            idle_time: data['idle_time'] || 0,
            time_correction: data['time_correction'] || 0,
            time_since_active: data['time_since_active'] || 0
          )
        end

        def to_s
          type_name = case @type
                      when ActivityType::NONE then 'NONE'
                      when ActivityType::INPUT then 'INPUT'
                      when ActivityType::UNLOCK then 'UNLOCK'
                      when ActivityType::SLEEP then 'SLEEP'
                      when ActivityType::LOCKED then 'LOCKED'
                      else 'UNKNOWN'
                      end
          "UserActivity(type: #{type_name}, idle: #{@idle_time}s, correction: #{@time_correction}s)"
        end
      end
    end
  end
end
