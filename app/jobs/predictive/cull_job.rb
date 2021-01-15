module Predictive
  class CullJob < ActiveJob::Base
    queue_as :medium

    def perform
      Tran.expired_predictions.delete_all
    end
  end
end
