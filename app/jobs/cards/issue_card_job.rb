module Cards
  class IssueCardJob < ActiveJob::Base
    class CardIssueError < StandardError
    end
    MAX_RETRY = 5

    queue_as :urgent

    def perform(id:, retry_count: 0)
      cir = CardIssueRecord.find_by(id: id)
      unless cir
        IssueCardJob.set(wait_until: 1.minute.from_now).perform_later(id: id)
        return true
      end

      owner_ids = cir.account.account_ownerships.pluck(:tp_owner_id)
      unless account_ownerships.all?(:present?)
        if retry_count > MAX_RETRY
          raise CardIssueError,
                "Account ##{cir.account_id} is missing owner IDs"
        end
        IssueCardJob
          .set(wait_until: 2.minutes.from_now)
          .perform_later(id: id, retry_count: retry_count + 1)
        return true
      end

      issuer = Cards::Issuer.new(card_issue_record: cir)
      issuer.process

      unless issuer.cir.processed_at.present?
        return true if ENV['SERVER_ENV'] != 'production'
        if retry_count > MAX_RETRY
          raise CardIssueError,
                "CardIssueRecord ##{cir.id} has not been processed after #{retry_count} tries"
        end
        IssueCardJob
          .set(wait_until: 2.minutes.from_now, retry_count: retry_count + 1)
          .perform_later(id: id)
      end
    end
  end
end
