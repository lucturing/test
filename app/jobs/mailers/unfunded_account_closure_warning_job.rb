module Mailers
  class UnfundedAccountClosureWarningJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:)
      user = User.find_by(id: user_id)
      return if user.blank?

      AccountMailer.unfunded_account_closure_warning(user: user).deliver_now
    end
  end
end
