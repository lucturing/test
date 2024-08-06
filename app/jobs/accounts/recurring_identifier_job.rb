module Accounts
  class RecurringIdentifierJob < ActiveJob::Base
    queue_as :low

    attr_reader :id

    def perform(id: nil, flow: nil)
      @id = id
      handle_bills if !flow || flow == RecurringItemStreams::Bills::FLOW
    end

    def handle_bills
      if id
        Account
          .find_by(id:)
          .sync_recurring_item_streams(flow: RecurringItemStreams::Bills::FLOW)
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
