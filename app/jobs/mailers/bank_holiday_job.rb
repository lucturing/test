module Mailers
  class BankHolidayJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      holidate = Date.current + 4.days
      return false if holidate.on_weekend?
      return false unless holidate.bank_holiday?

      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?

        BankHolidayMailer.bank_holiday(user, date: holidate).deliver
      else
        ::User
          .joins(:accounts)
          .merge(Account.open)
          .distinct
          .pluck(:id)
          .each { |id| ::Mailers::BankHolidayJob.perform_later(user_id: id) }
      end
    end
  end
end
