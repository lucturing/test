module Engagement
  class BankProfileUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(bank_id: nil)
      if bank_id
        bank = Bank.find(bank_id)

        updater = Engagement::BankCalculator.new(bank: bank)

        unless updater.update_profile
          ErrorLog.create(
            location: "#{self.class.name}#perform",
            message: 'Could not update bank EngagementProfile',
            data: {
              bank_id: bank.id,
              engagement_profile_id: bank.engagement_profile&.id,
              errors: updater.engagement_record&.errors&.full_messages
            }
          )
        end
      else
        Bank.active.find_each do |bank|
          self.class.perform_later(bank_id: bank.id)
        end
      end
    end
  end
end
