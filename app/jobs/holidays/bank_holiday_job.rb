module Holidays
  class BankHolidayJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      return false unless Date.tomorrow.bank_holiday?

      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?

        ActivityEvent.create!(
          event: Activity::Holidays::FundReminder::EVENT,
          user: user
        )
      else
        ::User
          .joins(:account)
          .merge(Account.active)
          .pluck(:id) do |id|
            ::Holidays::BankHolidayJob.perform_later(user_id: id)
          end
      end
    end
  end
end
