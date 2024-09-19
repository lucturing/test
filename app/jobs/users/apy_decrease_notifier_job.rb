module Users
  class ApyDecreaseNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(old_apy_string:, new_apy_string:, effective_date:, id: nil)
      if id
        user = User.find(id)
        AccountMailer.interest_rate_decrease(
          user:,
          old_apy_string:,
          new_apy_string:,
          effective_date: Date.parse(effective_date)
        ).deliver
      else
        Account.open_account_owner_ids.each do |user_id|
          ApyDecreaseNotifierJob.perform_later(
            id: user_id,
            old_apy_string:, new_apy_string:, effective_date:
          )
        end
      end
    end
  end
end
