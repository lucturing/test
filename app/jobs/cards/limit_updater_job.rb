module Cards
  class LimitUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        card = Card.find_by(id: id)
        card.update_risk_limits
      else
        Cards::Updater.enqueue_eligible_for_limit_update
      end
    end
  end
end
