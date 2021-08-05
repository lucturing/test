module Reports
  class MonthlyFeeJob < ActiveJob::Base
    queue_as :low

    def perform
      Report.create(
        requester: Admin.find_by(email: 'kevin@askzeta.com'),
        name: 'fees_csv',
        generation_date: 1.month.ago.end_of_month.to_date
      )
    end
  end
end
