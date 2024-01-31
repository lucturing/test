module Astra
  module Transfers
    class StatusChangeHandler
      attr_reader :astra_transfer, :original_status

      def initialize(astra_transfer:, original_status: nil)
        @astra_transfer = astra_transfer
        @original_status = original_status
      end

      def transfer
        @transfer ||= astra_transfer.astra_routine
      end

      def process
        if cancel_tp_upstream?
          @canceler =
            Transfers::Canceler.new(
              transfer: transfer,
              by_user: false,
              reason: 'Failed to transfer with Astra'
            )
          canceler.process
          if transfer.reload.status != 'canceled'
            Canary::Escalations::Sre.notify(
              'TP transfer cancelation failed - please rectify immediately.',
              { transfer_id: transfer.id }
            )
          end
        end
      end

      def cancel_tp_upstream?
        astra_transfer.status.in? AstraTransfer::CANCELLATION_STATUSES
      end
    end
  end
end
