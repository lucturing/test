module Accounts
  module FeatureGate
    class Toggler
      attr_reader :account, :feature, :errors

      def initialize(account:, feature:)
        @account = account
        @feature = feature
        @errors = []
      end

      def process
        RedisMutex.with_lock("Accounts::FeatureGate::Toggler.#{account.id}") do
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
            @errors << { field: 'account_features', error: 'failed to update' }
          end
        end
      rescue RedisMutex::LockError
        @errors << {
          field: 'account_features',
          error: 'cannot be updated at this time'
        }
      end
    end
  end
end
