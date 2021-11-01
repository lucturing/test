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

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def error_log(message, data)
      ErrorLog.create(
        location: "#{self.class}#process",
        message: message,
        source: account,
        data: data
      )
    end

    def process
      unless account.migrated_to.present?
        error_log(
          'Account could not be auto-closed from migration - no migrated object'
        )
      end

      account.tp_data(force_refresh: true)
      unless account.tp_data&.id.present?
        error_log(
          'Account could not be auto-closed from migration - tp response empty'
        )
      end

      unless account.available_balance == 0 && account.current_balance == 0
        error_log(
          'Account could not be auto-closed from migration - balance is not $0'
        )
      end

      response =
        account
          .vault_client
          .account_api
          .update(id: account.tp_id, params: { status: 'closed' })
          &.data

      unless response&.id
        error_log(
          'Account could not be auto-closed from migration - TP response to close was bad',
          response
        )
      end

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
