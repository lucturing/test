module Accounts
  module FeatureGate
    class Qualifier
      EVALUATORS = {
        astra: Accounts::FeatureGate::Astra,
        physical_cards: Accounts::FeatureGate::PhysicalCards,
        virtual_cards: Accounts::FeatureGate::VirtualCards,
        wires: Accounts::FeatureGate::Wires,
        mrdc: Accounts::FeatureGate::MobileRemoteDepositCapture,
        billpay_ach: Accounts::FeatureGate::BillpayAch,
        check_issue: Accounts::FeatureGate::CheckIssue,
        billpay_auto: Accounts::FeatureGate::BillpayAuto
      }.with_indifferent_access.freeze

      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?(feature)
        unless account.bank.active_features.include?(feature.to_sym)
          return false
        end

        evaluator = EVALUATORS[feature]
        return false if evaluator.blank?

        evaluator.new(account: account).qualified?
      end
    end
  end
end
