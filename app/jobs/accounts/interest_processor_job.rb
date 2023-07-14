module Accounts
  class InterestProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil, month: 1.month.ago.month, year: 1.month.ago.year)
      return true if ENV['SERVER_ENV'] == 'preprod'
      if id
        mas = MonthlyAccountSnapshot.find_by(id: id)
        return if mas.interest_processed_at
        InterestProcessor.new(snapshot: mas).process
      else
        Canary::Escalations::Slack.notify(
          "Paying Interest for #{month}/#{year}",
          channel: :eng
        )
        MonthlyAccountSnapshot
          .where(month: month, year: year, interest_processed_at: nil)
          .find_each { |mas| InterestProcessorJob.perform_later(id: mas.id) }
      end
    end
  end
end
