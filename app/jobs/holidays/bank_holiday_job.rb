module Holidays
  class BankHolidayJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      holidate = (Date.current.in_time_zone('America/New_York') + 1.day).to_date
      return false if holidate.on_weekend?
      return false unless holidate.bank_holiday?

      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?

        ActivityEvent.create!(
          event: Activity::Holidays::BankHoliday::EVENT,
          user: user
        )
      else
        ::User
          .joins(:accounts)
          .merge(::Account.open)
          .pluck(:id)
          .each { |id| ::Holidays::BankHolidayJob.perform_later(user_id: id) }
      end
    end
  end
end
