module Accounts
  module FeatureGate
    class MobileRemoteDepositCapture
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      # only enabled for team members
      def qualified?
        account.bank.has_feature?(:mrdc) && account.users.first&.team_member?
      end
    end
  end
end
