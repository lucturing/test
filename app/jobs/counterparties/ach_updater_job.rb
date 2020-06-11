module Counterparties
  class AchUpdaterJob < ActiveJob::Base
    queue_as :medium

    def perform(counterparty_id: nil)
      if counterparty_id
        AchUpdater.new(counterparty: Counterparty.find(counterparty_id)).process
      else
        Counterparty.eligible_for_ach_update.pluck(:id).map do |id|
          AchUpdaterJob.perform_later(counterparty_id: id)
        end
      end
    end
  end
end
