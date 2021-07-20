module Counterparties
  class AchUpdaterJob < ActiveJob::Base
    queue_as :medium

    def perform(counterparty_id: nil)
      if counterparty_id
        AchUpdater.new(counterparty: Counterparty.find(counterparty_id)).process
      else
        Counterparty.eligible_for_ach_update.find_each do |cp|
          unless cp.external_keys.present?
            AchUpdaterJob.perform_later(counterparty_id: cp.id)
          end
        end
      end
    end
  end
end
