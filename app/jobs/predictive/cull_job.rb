module Predictive
  class CullJob < ActiveJob::Base
    queue_as :urgent

    def perform
      PossibleTran.expired_predictions.update_all(expired_at: Time.now.utc)
    end
  end
end
