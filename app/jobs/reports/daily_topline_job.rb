module Reports
  class DailyToplineJob < ActiveJob::Base
    queue_as :low

    def perform
      Report.create(
        requester: Admin.find_by(email: 'will@askzeta.com'),
        name: 'topline_health_check_csv',
        generation_date: Date.current
      )
    end
  end
end
