module Cards
  class IssueCardJob < ActiveJob::Base
    queue_as :urgent
    sidekiq_options retry: 10

    def perform(id:)
      cir = CardIssueRecord.find_by(id: id)
      unless cir
        IssueCardJob.set(wait_until: 1.minute.from_now).perform_later(id: id)
        return true
      end

      issuer = Cards::Issuer.new(card_issue_record: cir)
      issuer.process

      unless issuer.cir.processed_at.present?
        IssueCardJob.set(wait_until: 2.minutes.from_now).perform_later(id: id)
      end
    end
  end
end
