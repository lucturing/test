module Canary
  module Monitors
    module Bills
      class PlaidSyncChecker
        def self.analyze_all
          Bill
            .liabilities
            .active
            .pluck(:id)
            .map do |id|
              Canary::Feeder.trigger(
                'bills.find_out_of_plaid_sync',
                { async: true, id: id }
              )
            end
        end

        attr_reader :bill

        def initialize(bill:)
          @bill = bill
        end

        def process
          return unless bill.source && bill.source.linked
          return unless bill.active?
          check_that_its_tracking
          check_that_its_syncing
          check_that_theres_not_too_many_payments
        end

        def log(message)
          ErrorLog.create(
            data: {
              id: bill.id
            },
            location: self.class,
            message: message,
            source: bill
          )
        end

        def check_that_theres_not_too_many_payments
          futures =
            bill.bill_payments.where(
              due_date: Date.current..1.month.from_now.to_date
            )

          return if futures.count <= 1

          log 'Liability Bill has too many payments in the next month'
        end

        def check_that_its_tracking
          future_synced_payments =
            bill.bill_payments.where('due_date >= ?', Date.current)

          return if future_synced_payments.present?

          log 'Liability Bill has not populated a future payment'
        end

        def check_that_its_syncing
          past_untracked_payments =
            bill
              .bill_payments
              .where('due_date <= ?', Date.current)
              .where(source_synced_at: nil)

          return if past_untracked_payments.count < 2

          log 'Liability Bill has too many unsynced bill payments'
        end
      end
    end
  end
end
