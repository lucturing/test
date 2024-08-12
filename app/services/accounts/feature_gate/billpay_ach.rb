module Accounts
  module FeatureGate
    class BillpayAch
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:billpay_ach)
      end
    end
  end
end
