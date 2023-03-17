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

          # @todo

          # return if source_has_zero_balance # $0 balance cant create bill payments
          check_that_its_tracking
          check_that_its_syncing
          # This check is no longer applicable now that we pre-create
          # bill payments up to your next unskipped payment or within
          # your bill reserve window.
          # check_that_theres_not_too_many_payments
        end

        def source_has_zero_balance
          ::Bills::CreditCardPaymentUpserter.new(bill: bill).payment_amount == 0
        end

        def log(message)
          unless ENV['SERVER_ENV'] == 'preprod'
            ErrorLog.create(
              data: {
                id: bill.id
              },
              location: self.class,
              message: message,
              source: bill
            )
          end
        end

        def check_that_theres_not_too_many_payments
          # futures = bill.bill_payments.where('due_date > ?', 1.day.from_now)
          # return if futures.count <= 1
          # log "Liability Bill #{bill.id} has too many payments in the next month"
        end

        def check_that_its_tracking
          future_synced_payments =
            bill.bill_payments.where('due_date >= ?', Date.current)

          return if future_synced_payments.present?
          bill.create_upcoming_payments
          # disable logging
          # log "Liability Bill #{bill.id} has not populated a future payment"
        end

        def check_that_its_syncing
          past_untracked_payments =
            bill
              .bill_payments
              .where('due_date <= ?', Date.current)
              .where(source_synced_at: nil)

          return if past_untracked_payments.count < 2
          # disable for now
          # log "Liability Bill #{bill.id} has too many unsynced bill payments"
        end
      end
    end
  end
end
