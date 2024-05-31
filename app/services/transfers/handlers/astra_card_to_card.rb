module Transfers
  module Handlers
    class AstraCardToCard < Base
      include Transfers::ProcessingHelpers::AstraCounterparty
      include TransferrableValidations
      attr_reader :astra_creator, :obj, :canceler

      delegate :from,
               :to,
               :amount_in_cents,
               :service,
               :account,
               :from_type,
               to: :transfer

      def process
        @obj = transfer
        validate_counterparty
        validate_counterparty_blacklist
        validate_amount_and_limit

        transfer.update(status: 'submitting')
        astra_response.success? ? handle_astra_success : handle_astra_error
        transfer.reload
      end

      def astra_creator
        @astra_creator ||= ::Astra::Routines::Creator.new(transfer: transfer)
      end

      private

      def counterparty
        @counterparty ||=
          if transfer.from.is_a?(Counterparty) && transfer.from.astra?
            transfer.from
          elsif transfer.to.is_a?(Counterparty) && transfer.to.astra?
            transfer.to
          else
            raise Transfers::ProcessingError.new(
                    'No Astra counterparty involved in Astra transfer'
                  )
          end
      end

      def astra_response
        return @astra_response if @astra_response
        astra_creator.process
        if astra_creator.errors.present?
          return(
            OpenStruct.new(
              'success?' => false,
              :data => OpenStruct.new(errors: astra_creator.errors)
            )
          )
        end
        @astra_response = astra_creator.response
      end

      def handle_astra_success
        return false unless astra_response.success?
        routine =
          AstraRoutine.create(
            ::Astra::Routines::ObjectMapper
              .map_to_local_schema(data: astra_response.data)
              .merge(transfer_id: transfer.id)
          )

        unless routine.persisted?
          ErrorLog.create(
            location: "#{self.class.name}#handle_astra_success",
            message: 'AstraRoutine could not be created',
            data: astra_response.data.to_h,
            source: transfer,
            escalation: ErrorLog::SRE_ESCALATION
          )
          return false
        end

        # At this point, Astra has created the routine which will spawn a transfer.
        # Should be nothing more to do at this stage.
        # enqueue a back up sync job for in 10 minutes incase webhooks fail.
        ::Astra::UserTransferSyncJob
          .set(wait_until: 10.minutes.from_now)
          .perform_later(user_id: transfer.creator.id)

        routine.persisted?
      end

      def handle_astra_error
        return false if astra_response.success?

        @canceler =
          Transfers::Canceler.new(
            transfer: transfer,
            by_user: false,
            reason: 'Failed to transfer with Astra'
          )
        canceler.process
        if transfer.reload.status != 'canceled'
          Canary::Escalations::Sre.notify(
            'Astra transfer cancelation failed - please rectify immediately.',
            { transfer_id: transfer.id }
          )
        end
      end
    end
  end
end
