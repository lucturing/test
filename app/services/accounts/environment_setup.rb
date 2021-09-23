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
      setup_limit_restrictions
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
      Accounts::CreateInternalCounterparty.new(account: account).create
      account.reload.internal_counterparty
    end

    def setup_limit_restrictions
      account_limits = %w[ach_credit ach_debit mrdc]
      account_limits.map do |type|
        period = 'day'
        if account.limit_restrictions.exists?(limit_type: type, period: period)
          next
        end

        amount =
          if type == 'ach_credit'
            Accounts::TransferVelocityComparator::CREDIT_LIMIT_IN_CENTS
          elsif type == 'ach_debit'
            Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
          else
            CheckDeposit::DEPOSIT_LIMIT_IN_CENTS
          end

        creator =
          Limits::Creator.new(
            creator: Admin.system_account,
            params: {
              creator_notes: "automated #{type} limit",
              limited_object: account,
              limit_type: type,
              period: period,
              amount_in_cents: amount,
              activate_on: Time.current
            }
          )
        creator.create
      end
    end
  end
end
