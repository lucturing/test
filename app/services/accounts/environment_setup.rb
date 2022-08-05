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
      Accounts::FeatureGate::Updater.new(account: account).process

      # @todo - This can go away, right @anna?
      unless account.bill_info.present?
        account.bill_info = BillInfo.create(account: account)
      end

      unless account.internal_counterparty
        Accounts::CreateInternalCounterparty.new(account: account).create
      end

      ProductTests::Assigner.new(scope: 'account', participant: account).process
      Referrals::CreateAccountLinks.new(account: account).process

      Limits::Upserter.new(limited_object: account).process
      Accounts::MonthRollover.new(account: account).initialize_new_account

      unless account.environment_setup_at
        account.update(environment_setup_at: Time.current)
      end
    end
  end
end
