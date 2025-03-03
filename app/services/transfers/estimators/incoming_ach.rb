module Transfers
  module Estimators
    class IncomingAch
      HOLD_DAYS = 3
      PROCESSING_DAYS = 3 # 3.2 business days; rounding down
      SAMEDAY_PROCESSING_DAYS = 2 # 2.2 business days; rounding down
      attr_reader :process_on, :service

      def initialize(process_on:, service: Transfer::DEFAULT_SERVICE)
        @process_on = process_on
        @service = service
      end

      def completion_date
        BankingDaysFrom.new(
          from: process_on,
          days_to_add: processing_days + HOLD_DAYS,
          historical: true
        ).calculate
      end

      private

      def processing_days
        sameday? ? SAMEDAY_PROCESSING_DAYS : PROCESSING_DAYS
      end

      def sameday?
        service == Transfer::SAMEDAY_SERVICE
      end

      def adjusted_process_on
        if process_on == Date.current && daily_batch_processed?
          process_on + 1.day
        else
          process_on
        end
      end

      def daily_batch_processed?
        BatchTracker.processed?(
          batch_type: BatchTracker.xfer_batch_type_for(service)
        )
      end
    end
  end
end
