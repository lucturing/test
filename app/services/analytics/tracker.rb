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

    EVENTS = {
      p2_claimed: 'P2_Claimed',
      p2_invited: 'P2_Invited',
      recurring_transfer_created: 'Auto_Transfer_Created',
      first_credit_transaction: 'First_Credit',
      funding_initiated: 'Funding_Initiated',
      funding_initiated_within_24hr: 'Funding_24_hours',
      funded: 'First_Time_Funding',
      direct_deposit: 'First_DD',
      closed_account: 'Closed_Account',
      linked_high_quality_account: 'LinkedBalanceQualityHigh'
    }.freeze

    TRACKER_CLASSES = {
      branch_async: Analytics::BranchTrackEventJob,
      branch: Analytics::Clients::Branch,
      facebook: Analytics::Clients::Facebook,
      google_analytics: Analytics::Clients::Ga,
      firebase: AsyncClientEvent
    }.freeze

    def initialize(user:, ip_address: nil)
      @user = user
      @ip_address = ip_address || last_ip_address(user)
    end

    # Can be used wherever you wish to track
    def track(event_name, trackers: [])
      AnalyticsEvent.create(user: user, name: event_name)

      trackers.each do |tracker_name|
        tracker_class = TRACKER_CLASSES[tracker_name]
        case tracker_name
        when :branch_async
          tracker_class.perform_later(
            global_id: user.global_id,
            event: event_name,
            ip: ip_address
          )
        when :branch
          tracker_class.track_custom(
            global_id: user.global_id,
            event: event_name,
            ip: ip_address
          )
        when :facebook, :google_analytics
          tracker_class.new.log_event(event_name: event_name, user: user)
        when :firebase
          tracker_class.create(user: user, name: event_name, target: 'firebase')
        end
      end
    end

    # Convenience methods & those with guard clauses ⬇
    def track_p2_claimed
      # Do not fire this event if the user has already gone through onboarding
      return unless user.accounts.count.zero?

      track(
        EVENTS.fetch(:p2_claimed),
        trackers: %i[branch_async facebook google_analytics]
      )
    end

    def track_p2_invited
      # Do not fire this event if the user has already gone through onboarding
      return unless user.accounts.count.zero?

      track(
        EVENTS.fetch(:p2_invited),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    def track_auto_transfer_created(recurring_transfer:)
      # Do not fire this event if user owns accounts with existing recurring transfers
      if RecurringTransfer
           .where.not(id: recurring_transfer.id)
           .exists?(account: user.accounts)
        return
      end

      track(
        EVENTS.fetch(:recurring_transfer_created),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    def track_funding_initiated(account:)
      # Do not fire this event if user has accounts that have already had cards issued
      # This clause is intended to eliminate previously-funded accounts (see Account#trigger_inital_funding)
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(cards_issued_at: nil)
           .exists?
        return
      end

      track(EVENTS.fetch(:funding_initiated), trackers: %i[branch firebase])

      Analytics::Clients::Branch.track_standard(
        global_id: user.global_id,
        event: 'PURCHASE',
        ip: ip_address
      )

      if account.created_at >= 24.hours.ago
        track(
          EVENTS.fetch(:funding_initiated_within_24hr),
          trackers: %i[branch facebook google_analytics firebase]
        )
      end
    end

    def track_first_time_funded(account:)
      # Do not fire this event if user already has funded accounts
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(initially_funded_at: nil)
           .exists?
        return
      end

      track(
        EVENTS.fetch(:funded),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    def track_first_credit_transaction(account:)
      # Do not fire this event if user already has funded accounts
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(first_transaction_at: nil)
           .exists?
        return
      end

      track(
        EVENTS.fetch(:first_credit_transaction),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    def track_direct_deposit(account:)
      # Do not fire this event if user already has accounts w/at least one direct deposit
      if user
           .accounts
           .where.not(id: account.id)
           .where.not(first_direct_deposit_at: nil)
           .exists?
        return
      end

      track(
        EVENTS.fetch(:direct_deposit),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    def track_account_closed
      track(
        EVENTS.fetch(:closed_account),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    def track_linked_high_quality_account
      track(
        EVENTS.fetch(:linked_high_quality_account),
        trackers: %i[branch facebook google_analytics firebase]
      )
    end

    private

    def last_ip_address(user)
      user.analytics_events.where.not(ip_address: nil).last&.ip_address
    end
  end
end
