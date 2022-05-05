module Predictive
  class CullJob < ActiveJob::Base
    queue_as :urgent

    def perform
      PossibleTran
        .where('expired_at IS NULL and expire_on < ?', Date.today)
        .update_all(expired_at: Time.current)
    end
  end
end
