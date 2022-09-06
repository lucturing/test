module Notifications
  class FraudScoring < Notifications::BaseSubscription
    subscribe to: Notifications::Event::FRAUD_DATA_UPDATE do |payload|
      Risk::UserScorer::UpserterJob.perform_later(id: payload.user_id)
    end
  end
end
