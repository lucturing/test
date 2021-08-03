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

          future_synced_payments =
            bill
              .bill_payments
              .where.not(source_synced_at: nil)
              .where('due_date > ?', Date.today)
          if future_synced_payments.empty?
            ErrorLog.create(
              data: {
                id: bill.id
              },
              location: self.class,
              message: 'Liability Bill has not populated a future payment',
              source: bill
            )
          end
        end
      end
    end
  end
end
