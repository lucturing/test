module Accounts
  class InterestCalculatorJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil, month: 1.month.ago.month, year: 1.month.ago.year)
      if id
        Accounts::InterestCalculator.new(
          account: Account.find_by(id: id),
          month: month,
          year: year
        ).save
      else
        start_range = Date.parse("#{year}-#{month}-01")
        Account
          .fbo
          .not_closed
          .not_pending_closure
          .interest_eligible
          .where('created_at <= ?', start_range.end_of_month)
          .where(tp_locked: [nil, false])
          .pluck(:id)
          .map do |id|
            Accounts::InterestCalculatorJob.perform_later(
              id: id,
              month: month,
              year: year
            )
          end
      end
    end
  end
end
