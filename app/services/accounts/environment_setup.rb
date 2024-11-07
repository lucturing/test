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

      Accounts::FeatureGate::Updater.new(account:).process

      unless account.internal_counterparty
        Accounts::CreateInternalCounterparty.new(account:).create
      end

      ProductTests::Assigner.new(scope: 'account', participant: account).process
      Limits::Upserter.new(limited_object: account).process
      Accounts::MonthRollover.new(account:).initialize_new_account
      if account.individual?
        # Individual accounts are zeta-pay-eligible by default
        account.update(zeta_pay_eligible: true)
      end
      Accounts::UserDataUpdaterJob.perform_later(id: account.id)

      return if account.environment_setup_at

      account.update(environment_setup_at: Time.current)
    end
  end
end
