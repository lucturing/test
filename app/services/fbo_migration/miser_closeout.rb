module FboMigration
  class MiserCloseout
    def self.enqueue_eligible_accounts
      Account
        .miser
        .not_closed
        .where(last_available_balance: 0, possible_close_date: nil)
        .pluck(:id)
        .map { |id| MiserCloseoutJob.perform_later(id: id) }
    end

    attr_reader :account, :transfer, :errors

    def initialize(account:)
      @account = account
      @errors = []
      validate
    end

    def error_log(message, data)
      @errors << message
      ErrorLog.create(
        location: "#{self.class}#process",
        message: message,
        source: account,
        data: data
      )
    end

    def validate
      if account.users.first.id.in?(UserStatus::EXCLUDED_USER_IDS) ||
           account.users.last.id.in?(UserStatus::EXCLUDED_USER_IDS)
        error_log(
          'Account could not be auto-closed from migration - user in exclusion list'
        )
      end
      unless account.tp_data(force_refresh: true)&.id.present?
        error_log(
          'Account could not be auto-closed from migration - tp response empty'
        )
      end

      unless account.migrated_to.present?
        error_log(
          'Account could not be auto-closed from migration - no migrated object'
        )
      end
    end

    def process
      return false if account.tp_status == 'closed' || errors.present?

      if account.available_balance == 0 && account.current_balance == 0
        request_close
      else
        if needs_interest_sweep?
          # last trans is interest. transfer balance and will close later
          transfer_funds
        else
          error_log(
            'Account could not be auto-closed from migration - balance is not $0'
          )
        end
      end
    end

    def needs_interest_sweep?
      last_interest =
        account
          .trans
          .where(
            created_at:
              1.month.ago.beginning_of_month..1.month.ago.end_of_month,
            name: 'Savings Boost'
          )
          .last
      last_interest &&
        account.available_balance == last_interest.amount_in_cents
    end

    def transfer_funds
      fbo_account = account.migrated_to
      unless fbo_account
        error_log(
          'Account could not be auto-closed from migration - balance is not $0'
        )
      end

      @transfer =
        Transfer::Creator.new(
          user: account.users.first,
          amount_in_cents: account.last_available_balance,
          from_type: 'Account',
          from_id: account.id,
          to_type: 'Account',
          to_id: fbo_account.id,
          process_on: Date.current,
          bypass_ach_limit: true,
          service: Transfer::ON_DEMAND_SERVICE,
          skip_notifications: true
        )

      if transfer && transfer.persisted?
        Transfers::Processors.new(transfer: transfer).process
      end
    end

    def request_close
      return true # @todo - disable this when im ready to run for real
      Accounts::Closer
        .new(account: account, by: Admin.system_account)
        .mark_pending_closure(
          possible_close_date: Date.today,
          closure_reason: 'migration to new account',
          initiated_by: 'zeta'
        )
    end
  end
end
