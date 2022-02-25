# DEPRECATED: Retaining as reference for future account migrations
module FboMigration
  class MiserCloseout
    def self.excluded_account_ids
      User
        .where(id: UserStatus::EXCLUDED_USER_IDS)
        .map { |u| u.accounts.miser.first.id }
        .uniq
    end

    def self.closure_ready_accounts
      Account
        .miser
        .not_demo
        .open
        .where(
          last_available_balance: 0,
          last_current_balance: 0,
          possible_close_date: nil
        )
        .where.not(id: excluded_account_ids)
        .select do |a|
          CheckDeposit.for_account_on_hold(account: a).empty? &&
            Transfer
              .not_canceled
              .where(account: a, from_type: 'Counterparty')
              .where('processed_at <= ?', Time.current)
              .where(transaction_appeared_at: nil)
              .empty?
        end
    end

    def self.enqueue_eligible_accounts
      closure_ready_accounts.map do |a|
        MiserCloseoutJob.perform_later(id: a.id)
      end
    end

    attr_reader :account, :transfer, :errors

    def initialize(account:)
      @account = account
      @errors = []
    end

    def error_log(message, data = {})
      @errors << message
      ErrorLog.create(
        location: "#{self.class}#process",
        message: message,
        source: account,
        data: data
      )
    end

    def process
      return false if account.status.in?(%w[closed close_pending])

      if account.users.first.id.in?(UserStatus::EXCLUDED_USER_IDS) ||
           account.users.last.id.in?(UserStatus::EXCLUDED_USER_IDS)
        return false
      end

      unless account.tp_data(force_refresh: true)&.id.present?
        error_log(
          'Account could not be auto-closed from migration - tp response empty'
        )
      end

      return false if account.closed? || errors.present?

      if account.available_balance == 0 && account.current_balance == 0
        request_close
      else
        # if needs_interest_sweep?
        # last trans is interest. transfer balance and will close later
        # transfer_funds
        # else
        error_log(
          'Account could not be auto-closed from migration - balance is not $0'
        )
        # end
      end
    end

    def needs_interest_sweep?
      return false unless account.migrated_to.present?
      return false if account.available_balance == 0
      last_interest =
        account
          .trans
          .where(
            created_at:
              1.month.ago.beginning_of_month..1.month.ago.end_of_month,
            name: 'Savings Boost'
          )
          .last

      if last_interest
        if account.available_balance == last_interest.amount_in_cents
          Transfer
            .where(
              account: account,
              amount_in_cents: last_interest.amount_in_cents,
              from: account
            )
            .where('process_on >= ?', Date.parse('31-10-2021'))
            .empty?
        else
          false
        end
      else
        false
      end
    end

    def transfer_funds
      fbo_account = account.migrated_to
      unless fbo_account
        error_log(
          'Account could not be auto-closed from migration - balance is not $0'
        )
      end

      @transfer =
        Transfers::Creator.new(
          user: account.users.first,
          data: {
            amount_in_cents: account.last_available_balance,
            from_type: 'Account',
            from_id: account.id,
            to_type: 'Account',
            to_id: fbo_account.id,
            process_on: Date.current,
            bypass_ach_limit: true,
            service: Transfer::ON_DEMAND_SERVICE,
            skip_notifications: true
          }
        ).create

      if transfer && transfer.persisted?
        Transfers::Processor.new(transfer: transfer).process
      end
    end

    def request_close
      ::Accounts::Closer
        .new(account: account, by: Admin.system_account)
        .mark_pending_closure(
          possible_close_date: Date.today,
          closure_reason: 'migration to new account',
          initiated_by: 'zeta'
        )
    end
  end
end
