module Accounts
  module FeatureGate
    class Astra
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:check_issue) &&
          account.users.select { |u| u.team_member? }.present?
      end
    end
  end
end
