module Users
  class InterestChangeNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:, new_rate:, effective_date:)
      user = User.find(id)
      AccountMailer.interest_rate_change(
        user: user,
        new_rate: new_rate,
        effective_date: effective_date
      ).deliver
    end
  end
end
