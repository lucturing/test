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
          action =
            if features.include?(feature)
              features.delete_if { |e| e == feature }
              'disabled'
            else
              features.append(feature)
              'enabled'
            end

          SystemLog.create(
            context: 'info',
            event: "feature_gate_#{action}",
            object: account,
            message:
              "Feature '#{feature}' #{action} for account ##{account.id}",
            data: {
              account_id: account.id,
              feature: feature
            }
          )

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
