module Accounts
  class EnvironmentSetup
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      if account.closed? || account.pending_close? ||
           account.skip_environment_setup
        return false
      end
      setup_bill_info

      setup_internal_counterparty
      Accounts::LimitsSetup.new(account: account).process
      unless account.environment_setup_at
        account.update(environment_setup_at: Time.current)
      end
    end

    def setup_bill_info
      return true if account.bill_info.present?
      account.bill_info = BillInfo.create(account: account)
    end

    def setup_internal_counterparty
      if account.internal_counterparty.present?
        return account.internal_counterparty
      end
      creator =
        Counterparties::ManualCreator.new(
          params:
            OpenStruct.new(
              account_id: account.id,
              payment_method: 'ach',
              account_number: account.account_number,
              account_type: account.account_type,
              context: Counterparty.contexts[:internal],
              name: account.name || account.tp_data.name,
              routing_number: account.routing_number,
              bank_name: account.bank.name
            ),
          user: account.primary_user
        )
      creator.process
      if creator.errors.present?
        ErrorLog.create(
          source: account,
          message: 'Internal Counterparty registration encountered errors',
          location: "#{self.class}#setup_internal_counterparty",
          data: {
            errors: creator.errors
          }
        )
      end
      account.reload.internal_counterparty
    end
  end
end
