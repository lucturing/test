module Accounts
  module FeatureGate
    class VirtualCards
      attr_reader :account

      def initialize(account: account)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:virtual_cards)
      end
    end
  end
end
