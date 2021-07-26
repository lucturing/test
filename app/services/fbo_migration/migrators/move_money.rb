module FboMigration
  module Migrators
    class MoveMoney < Base
      def migrate!
        # validate step
        schedule_book
        # ensure status changed
      rescue StandardError => lol
      end

      private

      def schedule_book
        raise FboMigration::Error unless book_transfer.create
      end

      def book_transfer
        ::Transfers::Creator.new(
          data: {
            amount_in_cents: funding_calculator.total_to_transfer,
            from_type: from_account.class.name,
            from_id: from_account.id,
            to_type: to_account.class.name,
            to_id: to_account.id,
            process_on: Date.current,
            process_now: true,
            service: Transfer::DEFAULT_SERVICE
          },
          user: user
        )
      end

      def funding_calculator
        FboMigration::FundsTransferCalculator.for(from_account)
      end
    end
  end
end
