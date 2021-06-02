module Transfers
  class DepositNotifierJob < ActiveJob::Base
    queue_as :low

    def perform
      Transfer.preload(:to, :from).where(
        status: 'sent',
        from_type: 'Counterparty',
        completion_estimate: Date.current + 1.day
      ).where.not(transaction_appeared_at: nil).order(created_at: :desc)
        .find_each do |transfer|
        next unless transfer.external_deposit?

        account = transfer.involved_account
        next if account.first_ach_deposit_available_at.present?

        account.mark_first_ach_deposit_funds_available

        ActivityEvent.create(
          account.users.map do |user|
            {
              user: user,
              event: Activity::Transfers::FirstDepositFundsAvailable::EVENT,
              meta: { id: transfer.id }
            }
          end
        )
      end
    end
  end
end
