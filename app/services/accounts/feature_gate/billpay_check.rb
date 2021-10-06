module Accounts
  module FeatureGate
    class BillpayCheck
      attr_reader :account

      def initialize(account: account)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:billpay_check)
      end
    end
  end
end
