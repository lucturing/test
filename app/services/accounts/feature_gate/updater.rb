module Accounts
  module FeatureGate
    class Updater
      attr_reader :bank, :feature

      def initialize(bank:, feature:)
        @bank = bank
        @feature = feature.to_sym
      end

      def process
        return false unless bank.has_feature?(feature)
        account_ids =
          bank
            .accounts
            .includes(trans: :transfer)
            .where.not('enabled_bank_features @> ?', "{#{feature}}")
            .select do |account|
              Accounts::FeatureGate::Qualifier
                .new(account: account)
                .qualified?(feature)
            end
            .map(&:id)

        return true if account_ids.blank?

        Account.where(id: account_ids).update_all(<<~SQL)
          enabled_bank_features = array_append(enabled_bank_features, '#{feature}')
        SQL

        SystemLog.create(
          context: 'info',
          event: 'feature_gate_enabled',
          object: bank,
          message:
            "Feature '#{feature}' enabled for qualified #{bank.name} accounts",
          data: {
            account_ids: account_ids
          }
        )
      end
    end
  end
end
