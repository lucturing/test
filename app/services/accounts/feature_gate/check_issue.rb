module Accounts
  module FeatureGate
    class CheckIssue
      REQUIRED_APP_VERSION = '3.0.2'
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:check_issue) && on_sufficient_app_version?
      end

      def on_sufficient_app_version?
        Users::AppVersionGate.new(
          required_version: REQUIRED_APP_VERSION,
          user_version: account.users.maximum(:last_app_version)
        ).access_permitted?
      end
    end
  end
end
