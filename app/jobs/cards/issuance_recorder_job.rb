module Cards
  class IssuanceRecorderJob < ActiveJob::Base
    class CardIssueError < StandardError
    end
    MAX_RETRY = 5

    queue_as :urgent

    def perform(account_id:, skip_notifications:, retry_count: 0)
      account = Account.find_by(id: account_id)
      unless account.present?
        Cards::IssuanceRecorderJob
          .set(wait_until: 1.minute.from_now)
          .perform_later(account_id: account_id)
        return true
      end

      # important to leave this separate as in the joint case, if any of the
      # array values is nil, we want the gate logic in the block below to trip.
      # compacting at this stage would stop that fail-safe
      owner_ids =
        if account.joint?
          account.account_ownerships.pluck(:tp_owner_id)
        else
          account.account_ownerships.pluck(:tp_owner_id).compact
        end

      unless owner_ids.present? && owner_ids.all?
        # notify SRE after 5 tries, but continue trying in BG
        if retry_count == MAX_RETRY
          Canary::Escalations::Sre.notify(
            "Card Issuing Failed - Account ##{account_id} is missing owner IDs",
            { location: "#{self}#perform", account_id: account.id }
          )
        end

        Cards::IssuanceRecorderJob
          .set(wait_until: 2.minutes.from_now)
          .perform_later(
            account_id: account_id,
            skip_notifications: skip_notifications,
            retry_count: retry_count + 1
          )
        return true
      end

      # only issue to users that have a tp_owner_id. Safety check is above this
      users_to_issue =
        account.account_ownerships.where.not(tp_owner_id: nil).map(&:user)

      users_to_issue.map do |user|
        Cards::IssuanceRecorder.new(
          user: user,
          account: account,
          skip_notifications: skip_notifications,
          card_product:
            CardProduct.default_physical(
              bank_client: account.bank_client,
              account_type: account.account_type
            )
        ).issue_first_card
      end

      unless account.cards_issued_at
        account.update(cards_issued_at: Time.current)
      end
      account.users.each do |u|
        Users::HiveSubscribeJob
          .set(wait_until: 1.minute.from_now)
          .perform_later(id: u.id, segments: ['funding'])
      end
    end
  end
end
