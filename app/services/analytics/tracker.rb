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

      def track_funding_initiated(user:, account:, ip_address: nil)
        ip = ip_address || last_ip_address(user)

        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'Funding_Initiated',
          ip: ip
        )
        Analytics::Clients::Branch.track_standard(
          global_id: user.global_id,
          event: 'PURCHASE',
          ip: ip
        )

        AsyncClientEvent.create(
          user: user,
          name: 'Funding_Initiated',
          target: 'firebase'
        )

        if account.created_at >= 24.hours.ago
          Analytics::Clients::Branch.track_custom(
            global_id: user.global_id,
            event: 'Funding_24_hours',
            ip: ip
          )
          Analytics::Clients::Facebook.new.log_event(
            event_name: 'Funding_24_hours',
            user: user
          )
          Analytics::Clients::Ga.new.log_event(
            event_name: 'Funding_24_hours',
            user: user
          )
          AsyncClientEvent.create(
            user: user,
            name: 'Funding_24_hours',
            target: 'firebase'
          )
        end
      end

      def track_first_time_funded(user:, ip_address: nil)
        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'First_Time_Funding',
          ip: ip_address || last_ip_address(user)
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'First_Time_Funding',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(
          event_name: 'First_Time_Funding',
          user: user
        )
        AsyncClientEvent.create(
          user: user,
          name: 'First_Time_Funding',
          target: 'firebase'
        )
      end

      def track_direct_deposit(user:, ip_address: nil)
        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'First_DD',
          ip: ip_address || last_ip_address(user)
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'First_DD',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(event_name: 'First_DD', user: user)
        AsyncClientEvent.create(
          user: user,
          name: 'First_DD',
          target: 'firebase'
        )
      end

      def track_account_closed(user:, ip_address: nil)
        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'Closed_Account',
          ip: ip_address || last_ip_address(user)
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'Closed_Account',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(
          event_name: 'Closed_Account',
          user: user
        )
        AsyncClientEvent.create(
          user: user,
          name: 'Closed_Account',
          target: 'firebase'
        )
      end

      def track_linked_high_quality_account(user:, ip_address: nil)
        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'LinkedBalanceQualityHigh',
          ip: ip_address || last_ip_address(user)
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'LinkedBalanceQualityHigh',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(
          event_name: 'LinkedBalanceQualityHigh',
          user: user
        )
        AsyncClientEvent.create(
          user: user,
          name: 'LinkedBalanceQualityHigh',
          target: 'firebase'
        )
      end

      private

      def last_ip_address(user)
        user.analytics_events.where.not(ip_address: nil).last&.ip_address
      end
    end
  end
end
