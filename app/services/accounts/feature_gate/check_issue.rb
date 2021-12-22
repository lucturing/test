module Accounts
  module FeatureGate
    class CheckIssue
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account.bank.has_feature?(:check_issue) && attestation_complete?
      end

      def attestation_complete?
        account
          .users
          .map(&:profile)
          .select { |p| p.dec_2021_attestation_at.present? }
          .present?
      end
    end
  end
end
