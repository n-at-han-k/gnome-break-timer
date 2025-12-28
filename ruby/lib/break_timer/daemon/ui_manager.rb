# frozen_string_literal: true

require_relative 'util/simple_focus_manager'

module BreakTimer
  module Daemon
    # Central place to manage UI throughout the application.
    # Maintains a simple, modal structure using SimpleFocusManager.
    class UIManager < Util::SimpleFocusManager
      TRANSIENT_NOTIFICATION_INTERVAL_SECONDS = 30

      attr_reader :application, :session_status

      def initialize(application, session_status)
        super()
        @application = application
        @session_status = session_status
        @transient_notification_timeout_ids = {}

        @session_status.on_unlocked { handle_session_unlocked }
      end

      def init
        true
      end

      def show_notification(id, notification)
        @application.send_notification(id, notification)
      end

      def show_transient_notification(id, notification)
        @application.send_notification(id, notification)

        # Cancel any existing timeout for this notification
        if @transient_notification_timeout_ids[id]
          GLib.source_remove(@transient_notification_timeout_ids[id])
          @transient_notification_timeout_ids.delete(id)
        end

        if @session_status.locked?
          # Will be withdrawn when session unlocks
          @transient_notification_timeout_ids[id] = 0
        else
          # Withdraw after timeout
          @transient_notification_timeout_ids[id] = GLib.timeout_add_seconds(
            TRANSIENT_NOTIFICATION_INTERVAL_SECONDS
          ) do
            @application.withdraw_notification(id)
            @transient_notification_timeout_ids.delete(id)
            GLib::SOURCE_REMOVE
          end
        end
      end

      def hide_notification(id)
        @application.withdraw_notification(id)
      end

      def play_sound_from_id(event_id)
        # Use canberra or gsound to play sound
        # For now, this is a placeholder
        system("canberra-gtk-play -i #{event_id} 2>/dev/null &")
      rescue StandardError => e
        warn "Error playing sound: #{e.message}"
      end

      def lock_screen
        @session_status.lock_screen unless @session_status.locked?
      end

      def add_break(break_view)
        @application.hold
      end

      def remove_break(break_view)
        release_focus(break_view)
        @application.release
      end

      private

      def handle_session_unlocked
        @transient_notification_timeout_ids.each do |id, source_id|
          @application.withdraw_notification(id)
          GLib.source_remove(source_id) if source_id.positive?
        end
        @transient_notification_timeout_ids.clear
      end
    end
  end
end
