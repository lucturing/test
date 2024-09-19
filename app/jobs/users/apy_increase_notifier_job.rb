module Users
  class ApyIncreaseNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:, new_rate:, effective_date:)
      user = User.find(id)
      AccountMailer.interest_rate_change(
        user:,
        new_rate:,
        effective_date: Date.parse(effective_date)
      ).deliver
    end
  end
end
