module FboMigration
  module Migrators
    class MoveMoney < Base
      def migrate!
        # validate step
        schedule_book
        # ensure status changed
      rescue FboMigration::Error
        ErrorLog.create(
          location: "#{self.class}#migrate!",
          message:
            "Unable to schedule book transfer for #{funding_calculator.total_to_transfer}",
          data: {
            user_id: user.id,
            from_account_id: from_account.id,
            to_account_id: to_account.id
          },
          source: from_account
        )
      end

      private

      def schedule_book
        book_transfer.create
        if book_transfer.errors.present?
          raise FboMigration::Error, book_transfer.errors
        end
      end

      def book_transfer
        @book_transfer ||=
          ::Transfers::Creator.new(
            data: {
              amount_in_cents: funding_calculator.total_to_transfer,
              from_type: from_account.class.name,
              from_id: from_account.id,
              to_type: to_account.class.name,
              to_id: to_account.id,
              process_on: Date.current,
              process_now: true,
              service: Transfer::DEFAULT_SERVICE,
              skip_notifications: true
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
