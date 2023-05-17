module Accounts
  module FeatureGate
    class Updater
      attr_reader :account, :feature

      def initialize(account:, feature: nil)
        @account = account
        @feature = feature&.to_sym
      end

      def process
        unless feature
          handle_all_features
          return
        end

        return false unless account.bank.has_feature?(feature)
        bank_feature #finds or creates so we have the record for the future

        return true unless qualified?

        bank_feature.enable!

        SystemLog.create(
          context: 'info',
          event: 'feature_gate_enabled',
          source: account,
          message: "Feature '#{feature}' enabled for account ##{account.id}",
          data: {
            account_ids: [account.id]
          }
        )
      end

      def handle_all_features
        account
          .bank
          .active_features
          .map { |f| Updater.new(account: account, feature: f).process }
      end

      def qualified?
        Accounts::FeatureGate::Qualifier
          .new(account: account)
          .qualified?(feature)
      end

      def bank_feature
        return @bank_feature if @bank_feature

        @bank_feature = account.bank_features.find_by(name: feature.to_s)

        unless @bank_feature
          begin
            @bank_feature = account.bank_features.create(name: feature.to_s)
          rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
            @bank_feature = account.bank_features.find_by(name: feature.to_s)
          end
        end

        @bank_feature
      end
    end
  end
end
