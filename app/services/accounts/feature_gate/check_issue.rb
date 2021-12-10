module Accounts
  module FeatureGate
    class CheckIssue
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        unless account.users.any? { |u| u.features.include?('mail_a_check_v2') }
          return
        end
        account.bank.has_feature?(:check_issue)
      end
    end
  end
end
