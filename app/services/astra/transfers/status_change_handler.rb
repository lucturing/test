module Astra
  module Transfers
    class StatusChangeHandler
      attr_reader :astra_transfer, :original_status

      def initialize(astra_transfer:, original_status: nil)
        @astra_transfer = astra_transfer
        @original_status = original_status
      end

      def transfer
        @transfer ||= astra_transfer.astra_routine.transfer
      end

      def process
        if canceled_upstream?
          ::Transfers::Canceler.new(
            transfer: transfer,
            by_user: false,
            reason: 'Failed to transfer with Astra'
          ).process

          fee_adjustment =
            InternalAdjustment.find_by(
              code: Fee::ASTRA_ACH_CREDIT_FEE_KEY,
              source: transfer
            )

          refunder = InternalAdjustments::Refunder.new(ia: fee_adjustment)
          refunder.process
          if refunder.errors.present?
            ErrorLog.create(
              location: "#{self.class.name}#process",
              message: 'Failed to refund fee for canceled Astra transfer',
              data: {
                transfer_id: transfer.id,
                errors: refunder.errors
              },
              escalation: ErrorLog::SRE_ESCALATION
            )
          end

          if transfer.reload.status != 'canceled'
            Canary::Escalations::Sre.notify(
              'TP transfer cancelation failed - please rectify immediately.',
              { transfer_id: transfer.id }
            )
          end
        end
      end

      def canceled_upstream?
        astra_transfer.status.in? AstraTransfer::CANCELLATION_STATUSES
      end
    end
  end
end
