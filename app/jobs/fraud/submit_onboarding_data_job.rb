module Fraud
  class SubmitOnboardingDataJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:)
      user = User.find_by(id: user_id)
      raise SafeJobRetryError unless user.present?

      unless Fraud::SubmitOnboardingData.new(user: user).process
        raise SafeJobRetryError
      end
    end
  end
end
