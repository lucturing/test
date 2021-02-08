module Cards
  class IssueCardJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      cir = CardIssueRecord.find_by(id: id)
      unless cir
        IssueCardJob.set(wait_until: 1.minute.from_now).perform_later(id: id)
        return true
      end

      user = User.find_by(id: cir.user_id)
      raise MissingUserError.new unless user && user.tp_person_id

      account = Account.find_by(id: cir.account_id)
      raise MissingAccountError.new unless account && account.tp_id

      return true if Card.where(user: user, account: account).exists?

      begin
        Treasury::Card.new.issue_for_person_to_account(
          person_id: user.tp_person_id,
          account_id: account.tp_id,
          idempotency_key: cir.idempotency_key
        )
        cir.update(processed_at: Time.now.utc)
      rescue Treasury::Errors::CardIssueError => e
        return true if ENV['SERVER_ENV'] != 'production'
        if cir.created_at >= 5.minutes.ago
          Raven.capture_message(e.message, extra: { card_issue_record_id: id })
        end
        IssueCardJob.set(wait_until: 2.minutes.from_now).perform_later(id: id)
      end
    end
  end
end
