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
      setup_product_test_assignment
      handle_instant_issue_product_test
      setup_referral_links

      Limits::Upserter.new(limited_object: account).process
      unless account.environment_setup_at
        account.update(environment_setup_at: Time.current)
      end
      Accounts::MonthRollover.new(account: account).initialize_new_account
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

    def setup_product_test_assignment
      ProductTests::Assigner.new(scope: 'account', participant: account).process
    end

    def handle_instant_issue_product_test
      if account.reload.product_test_participant?(
           test_name: ProductTests::Name::FUNDING_FLOW_V5_5,
           variant: 'test_b'
         )
        account.issue_cards
      end
    end

    def setup_referral_links
      Referrals::CreateAccountLinks.new(account: account).process
    end
  end
end
