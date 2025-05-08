module Users
  class AccountsWereSunsetJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      user = User.find(id)
      UserMailer.account_was_sunset(user:).deliver
    end
  end
end
