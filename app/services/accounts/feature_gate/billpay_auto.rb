module Accounts
  module FeatureGate
    class BillpayAuto
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.users.first&.team_member? || false
      end
    end
  end
end
