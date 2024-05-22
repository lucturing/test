module Accounts
  module FeatureGate
    class Astra
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:astra)
      end
    end
  end
end
