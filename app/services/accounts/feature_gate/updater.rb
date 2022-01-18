module Accounts
  module FeatureGate
    class Updater
      attr_reader :account, :feature

      def initialize(account:, feature: nil)
        @account = account
        @feature = feature&.to_sym
      end

      def process
        if feature
          return false unless account.bank.has_feature?(feature)
          return true unless qualified?

          account.update!(enabled_bank_features: enabled_features)

          SystemLog.create(
            context: 'info',
            event: 'feature_gate_enabled',
            object: account,
            message: "Feature '#{feature}' enabled for account ##{account.id}",
            data: {
              account_ids: [account.id]
            }
          )
        else
          account
            .bank
            .active_features
            .map { |f| Updater.new(account: account, feature: f).process }
        end
      end

      def enabled_features
        (account.enabled_bank_features + [feature]).uniq.compact
      end

      def qualified?
        Accounts::FeatureGate::Qualifier
          .new(account: account)
          .qualified?(feature)
      end
    end
  end
end
