module Accounts
  class FeatureGateUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(bank_id: nil)
      bank = Bank.find_by(id: bank_id)

      if bank.present?
        bank.active_features.each do |feature|
          Accounts::FeatureGate::Updater.new(bank: bank, feature: feature)
            .process
        end
      else
        Bank.find_each { |b| self.class.perform_later(bank_id: b.id) }
      end
    end
  end
end
