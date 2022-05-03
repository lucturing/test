module Accounts
  module FeatureGate
    class BillpayAuto
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:billpay_auto)
      end
    end
  end
end
