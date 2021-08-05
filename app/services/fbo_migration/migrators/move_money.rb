module FboMigration
  module Migrators
    class MoveMoney < Base
      include ApplicationHelper
      BEGINNING_STATUS = FboPendingMigration.statuses[:move_money_started]
      SUCCESS_STATUS = FboPendingMigration.statuses[:move_money_completed]
      ERROR_STATUS = FboPendingMigration.statuses[:move_money_error]

      def process
        RedisMutex.with_lock(key) do
          update_fbo_migration { schedule_book unless money_already_moved? }
        end
        errors.blank?
      end

      private

      def key
        "#{self.class.name}.#{from_account.id}"
      end

      def money_already_moved?
        IdempotencyKey.create(key: key, location: self.class.name)
        false
      rescue ActiveRecord::RecordNotUnique
        true
      end

      def error_message(e = nil)
        "Unable to schedule book transfer for #{cents_to_dollars_string funding_calculator.total_to_transfer}"
      end

      def schedule_book
        # TODO: @annarankin Determine the best way to do this now that it's no longer a book
        return unless funding_calculator.total_to_transfer > 0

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

      def active_subaccounts
        from_account.subaccounts.active.reload
      end
    end
  end
end
