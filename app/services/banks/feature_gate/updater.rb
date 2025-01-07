module Banks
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
          BankFeature
          .joins(:account)
          .where(
            name: feature.to_s,
            activated_at: nil,
            admin_overrider_id: nil,
            account: {
              bank:
            }
          )
          .select do |bf|
            Accounts::FeatureGate::Qualifier
              .new(account: bf.account)
              .qualified?(feature)
          end
            .map(&:account_id)

        return true if account_ids.blank?

        BankFeature
          .where(
            name: feature.to_s,
            account_id: account_ids,
            admin_overrider_id: nil,
            activated_at: nil
          )
          .update_all(activated_at: Time.current,
                      updated_at: Time.current)

        SystemLog.create(
          context: 'info',
          event: 'feature_gate_enabled',
          source: bank,
          message:
            "Feature '#{feature}' enabled for qualified #{bank.name} accounts",
          data: {
            account_ids:
          }
        )
      end
    end
  end
end
