module Cards
  class CardOnItsWayJob < ActiveJob::Base
    queue_as :low

    def perform(card_issue_record_id: nil)
      if card_issue_record_id
        # find CIR and send email if not yet sent
        cir = CardIssueRecord.find_by(id: card_issue_record_id)
        return if cir&.skip_notifications? || cir&.notifications_sent?
        return unless cir.card&.physical?
        return if cir.card.terminated?

        ActivityEvent.create(
          user: cir.user,
          event: Activity::Accounts::CardOnItsWay::EVENT,
          meta: {
            id: cir.account_id,
            card_id: cir.card_id
          }
        )
        cir.update(notifications_sent_at: Time.current)
      else
        CardIssueRecord
          .where(
            notifications_sent_at: nil,
            created_at: yesterday.beginning_of_day..yesterday.end_of_day,
            skip_notifications: false
          )
          .where.not(card_id: nil)
          .pluck(:id)
          .each { |id| CardOnItsWayJob.perform_later(card_issue_record_id: id) }
      end
    end

    def yesterday
      @yesterday ||= (Time.current - 1.day).to_date
    end
  end
end
