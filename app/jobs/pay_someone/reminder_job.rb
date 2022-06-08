module PaySomeone
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      transfers_by_creator =
        Transfer
          .not_completed
          .not_canceled
          .not_errored
          .from_bill_payment
          .paysomeone
          .where(reminder_sent_at: nil)
          .where(process_on: Date.current + 1.day)
          .each_with_object(Hash.new([])) do |transfer, memo|
            memo[transfer.creator_id] += [transfer]
          end

      transfers_by_creator.each do |(user_id, transfers)|
        user = User.find_by(id: user_id)
        TransferMailer.reminder(user: user, transfers: transfers).deliver
        transfers.each { |xfer| xfer.update(reminder_sent_at: Time.current) }
      end
    end
  end
end
