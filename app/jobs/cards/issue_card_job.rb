module Cards
  class IssueCardJob < ActiveJob::Base
    queue_as :urgent

    def perform(user_id:, account_id:)
      user = User.find_by(id: user_id)
      raise MissingUserError.new unless user && user.tp_person_id

      account = Account.find_by(id: account_id)
      raise MissingAccountError.new unless account && account.tp_id

      if Card.where(user: user, account: account).exists?
        raise Treasury::Errors::CardIssueError.new(
                "User ##{user_id} already has a card for Account ##{account_id}"
              )
      end
      begin
        Treasury::Card.new.issue_for_person_to_account(
          person_id: user.tp_person_id, account_id: account.tp_id
        )
      rescue Treasury::Errors::CardIssueError => e
        Raven.capture_message(
          e.message,
          extra: { user_id: user_id, account_id: account_id }
        )
        IssueCardJob.set(wait_until: 2.minutes.from_now).perform_later(
          user_id: user_id, account_id: account_id
        )
      end
    end
  end
end
