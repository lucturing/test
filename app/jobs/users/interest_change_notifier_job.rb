module Users
  class InterestChangeNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      user = User.find(id)
      AccountMailer.interest_rate_change(user: user).deliver
    end
  end
end
