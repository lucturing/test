module Accounts
  module FeatureGate
    class AdminUpdater
      attr_reader :account, :feature, :errors

      def initialize(account:, feature:)
        @account = account
        @feature = feature&.to_sym
        @errors = []
      end

      def process
        RedisMutex.with_lock(
          "Accounts::FeatureGate::AdminUpdater.#{account.id}"
        ) do
          return false unless account.bank.has_feature?(feature)
          features = account.enabled_bank_features

          if features.include?(feature)
            features.delete_if { |e| e == feature }
            SystemLog.create(
              context: 'info',
              event: 'feature_gate_disabled',
              object: account,
              message: "Feature '#{feature}' disabled for account ##{account}",
              data: {
                account_id: account.id,
                feature: feature
              }
            )
          else
            return unless qualified?
            features.append(feature)
            SystemLog.create(
              context: 'info',
              event: 'feature_gate_enabled',
              object: account,
              message:
                "Feature '#{feature}' enabled for account ##{account.id}",
              data: {
                account_id: account.id,
                feature: feature
              }
            )
          end

          unless account.update(enabled_bank_features: features.uniq.compact)
            return(
              @errors << {
                field: 'account_features',
                error: 'Failed to update'
              }
            )
          end
        end
      rescue RedisMutex::LockError
        @errors << {
          field: 'accountFeatures',
          error: 'Cannot be updated at this time'
        }
      end

      def qualified?
        Accounts::FeatureGate::Qualifier
          .new(account: account)
          .qualified?(feature)
      end
    end
  end
end
