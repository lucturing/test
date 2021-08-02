module Canary
  module Monitors
    module Bills
      class PlaidSyncChecker
        def self.analyze_all
          Bill
            .liabilities
            .active
            .pluck(:id)
            .map { |id| Canary::Feeder.trigger(task, { async: true, id: id }) }
        end

        attr_reader :bill

        def initialize(bill:)
          @bill = bill
        end

        def process
          return unless bill.source && bill.source.linked
          return unless bill.active?

          unless bill.bill_payments.where('due_date > ?', Date.today).exists?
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
