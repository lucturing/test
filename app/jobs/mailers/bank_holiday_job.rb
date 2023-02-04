module Mailers
  class BankHolidayJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      return false unless (Date.current + 4.days).bank_holiday?

      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?

        BankHolidayMailer.bank_holiday(user, date: Date.current + 4.days)
      else
        ::User
          .joins(:account)
          .merge(Account.active)
          .pluck(:id) do |id|
            ::Mailers::BankHolidayJob.perform_later(user_id: id)
          end
      end
    end
  end
end
