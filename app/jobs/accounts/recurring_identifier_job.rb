module Accounts
  class RecurringIdentifierJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        Account
          .find_by(id:)
          .sync_recurring_item_streams
      else
        Tran
          .real
          .not_archived
          .joins(:category)
          .where(
            transfer_id: nil,
            check_deposit_id: nil,
            bill_payment_id: nil,
            occurred_at: 24.hours.ago..Time.current,
            category: {
              name:
                RecurringItemStreams::BillQualifiers::Base::WHITELIST_CATEGORIES
            }
          )
          .distinct(:account_id)
          .pluck(:account_id)
          .map { |i| RecurringIdentifierJob.perform_later(id: i) }
      end
    end
  end
end
