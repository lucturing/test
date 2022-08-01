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
        f = account.bank_features.find_by(name: feature)
        return false unless f
        action =
          if f.active?
            f.disable!(admin: nil)
            'disabled'
          else
            f.enable!
            'enabled'
          end

        SystemLog.create(
          context: 'info',
          event: "feature_gate_#{action}",
          object: account,
          message: "Feature '#{feature}' #{action} for account ##{account.id}",
          data: {
            account_id: account.id,
            feature: feature
          }
        )
      end
    end
  end
end
