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
            reason: error_code.message
          ).process

          fee_adjustment =
            InternalAdjustment.find_by(
              code: Fee::ASTRA_ACH_CREDIT_FEE_KEY,
              source: transfer
            )

          unless fee_adjustment.status == 'canceled'
            # Fee was already canceled out and didnt process.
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
          end

          if transfer.reload.status != 'canceled'
            Canary::Escalations::Sre.notify(
              'TP transfer cancelation failed - please rectify immediately.',
              { transfer_id: transfer.id }
            )
          end

          if error_code.smells_fraudy?
            Canary::Escalations::Cx.notify(
              summary: 'Astra Transfer returned for potential fraud',
              data: {
                user_id: transfer.creator.id,
                account_id: transfer.account.id,
                transfer_id: transfer.id,
                failure_reason: astra_transfer.failure_reason
              }
            )
          end
        elsif astra_transfer.status == AstraTransfer::PROCESSED_STATUS
          ::Transfers::Updater.new(transfer: transfer).process
        end
      end

      def error_code
        @error_code ||=
          Astra::Transfers::ErrorCode.new(
            failure_reason: astra_transfer.failure_reason
          )
      end

      def canceled_upstream?
        astra_transfer.status.in? AstraTransfer::CANCELLATION_STATUSES
      end
    end
  end
end
