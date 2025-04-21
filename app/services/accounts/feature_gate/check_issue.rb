module Accounts
  module FeatureGate
    class CheckIssue
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        false
        # account.bank.has_feature?(:check_issue)
      end
    end
  end
end
