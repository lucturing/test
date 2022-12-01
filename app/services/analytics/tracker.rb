module Analytics
  class Tracker
    class << self
      def method_missing(method_name, **kwargs)
        initialization_args = kwargs.slice(:user, :ip_address)
        other_args = kwargs.except(:user, :ip_address)
        new(**initialization_args).send(method_name, **other_args)
      rescue ArgumentError
        super
      end
    end

    attr_reader :user, :ip_address

    def initialize(user:, ip_address: nil)
      @user = user
      @ip_address = ip_address || last_ip_address(user)
    end

    def track_p2_claimed
      # Do not fire this event if the user has already gone through onboarding
      return unless user.accounts.count.zero?

      Analytics::BranchTrackEventJob.perform_later(
        global_id: user.global_id,
        event: 'P2_Claimed',
        ip: ip_address
      )
      Analytics::Clients::Facebook.new.log_event(
        event_name: 'P2_Claimed',
        user: user
      )
      Analytics::Clients::Ga.new.log_event(event_name: 'P2_Claimed', user: user)
    end

    def track_p2_invited
      # Do not fire this event if the user has already gone through onboarding
      return unless user.accounts.count.zero?

      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'P2_Invited',
        ip: ip_address
      )
      Analytics::Clients::Facebook.new.log_event(
        event_name: 'P2_Invited',
        user: user
      )
      Analytics::Clients::Ga.new.log_event(event_name: 'P2_Invited', user: user)
      AsyncClientEvent.create(
        user: user,
        name: 'P2_Invited',
        target: 'firebase'
      )
    end

    def track_auto_transfer_created(recurring_transfer:)
      # Do not fire this event if user owns accounts with existing recurring transfers
      if RecurringTransfer
           .where.not(id: recurring_transfer.id)
           .exists?(account: user.accounts)
        return
      end

      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'Auto_Transfer_Created',
        ip: ip_address
      )
      Analytics::Clients::Facebook.new.log_event(
        event_name: 'Auto_Transfer_Created',
        user: user
      )
      Analytics::Clients::Ga.new.log_event(
        event_name: 'Auto_Transfer_Created',
        user: user
      )
      AsyncClientEvent.create(
        user: user,
        name: 'Auto_Transfer_Created',
        target: 'firebase'
      )
    end

    def track_funding_initiated(account:)
      # Do not fire this event if user has accounts that have already had cards issued
      # This clause is intended to eliminate previously-funded accounts (see Account#issue_cards)
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(cards_issued_at: nil)
           .exists?
        return
      end

      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'Funding_Initiated',
        ip: ip_address
      )
      Analytics::Clients::Branch.track_standard(
        global_id: user.global_id,
        event: 'PURCHASE',
        ip: ip_address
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
          ip: ip_address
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

    def track_first_time_funded(account:)
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(initially_funded_at: nil)
           .exists?
        return
      end
      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'First_Time_Funding',
        ip: ip_address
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

    def track_direct_deposit(account:)
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(first_direct_deposit_at: nil)
           .exists?
        return
      end

      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'First_DD',
        ip: ip_address
      )
      Analytics::Clients::Facebook.new.log_event(
        event_name: 'First_DD',
        user: user
      )
      Analytics::Clients::Ga.new.log_event(event_name: 'First_DD', user: user)
      AsyncClientEvent.create(user: user, name: 'First_DD', target: 'firebase')
    end

    def track_account_closed
      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'Closed_Account',
        ip: ip_address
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

    def track_linked_high_quality_account
      Analytics::Clients::Branch.track_custom(
        global_id: user.global_id,
        event: 'LinkedBalanceQualityHigh',
        ip: ip_address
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
