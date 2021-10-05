module Accounts
  module FeatureGate
    class Wires
      attr_reader :account

      def initialize(account: account)
        @account = account
      end

      def qualified?
        false
      end
    end
  end
end
