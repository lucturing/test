module Accounts
  module FeatureGate
    class PhysicalCards
      attr_reader :account

      def initialize(account: account)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:physical_cards)
      end
    end
  end
end
