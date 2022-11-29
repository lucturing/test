module Analytics
  class Tracker
    class << self
      def track_p2_claimed(user:, ip_address: nil)
        Analytics::BranchTrackEventJob.perform_later(
          global_id: user.global_id,
          event: 'P2_Claimed',
          ip: ip_address || last_ip_address(user)
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'P2_Claimed',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(
          event_name: 'P2_Claimed',
          user: user
        )
      end

      def track_p2_invited(user:, ip_address: nil)
        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'P2_Invited',
          ip: ip_address || last_ip_address(user)
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'P2_Invited',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(
          event_name: 'P2_Invited',
          user: user
        )
        AsyncClientEvent.create(
          user: user,
          name: 'P2_Invited',
          target: 'firebase'
        )
      end

      def track_auto_transfer_created(recurring_transfer:, ip_address: nil)
        is_first =
          RecurringTransfer.where(account_id: recurring_transfer.account_id)
            .count < 2
        if is_first
          initial_user =
            recurring_transfer.account.users.order(:created_at).first
          Analytics::Clients::Branch.track_custom(
            global_id: initial_user.global_id,
            event: 'Auto_Transfer_Created',
            ip: ip_address || last_ip_address(initial_user)
          )
          Analytics::Clients::Facebook.new.log_event(
            event_name: 'Auto_Transfer_Created',
            user: initial_user
          )
          Analytics::Clients::Ga.new.log_event(
            event_name: 'Auto_Transfer_Created',
            user: initial_user
          )
          AsyncClientEvent.create(
            user: initial_user,
            name: 'Auto_Transfer_Created',
            target: 'firebase'
          )
        end
      end

      private

      def last_ip_address(user)
        user.analytics_events.where.not(ip_address: nil).last&.ip_address
      end
    end
  end
end
