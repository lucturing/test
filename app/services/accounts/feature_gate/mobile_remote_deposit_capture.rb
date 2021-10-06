module Accounts
  module FeatureGate
    class MobileRemoteDepositCapture
      attr_reader :account

      def initialize(account: account)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:mrdc)
      end
    end
  end
end
