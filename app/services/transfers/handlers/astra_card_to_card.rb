module Transfers
  module Handlers
    class AstraCardToCard < Base
      include Transfers::ProcessingHelpers::AstraCounterparty
      include TransferrableValidations
      attr_reader :obj, :canceler

      delegate :from,
               :to,
               :amount_in_cents,
               :service,
               :account,
               :from_type,
               to: :transfer

      def process
        @obj = transfer
        validate_zeta_card
        validate_counterparty
        validate_counterparty_blacklist
        validate_amount_and_limit

        if errors.present?
          ErrorLog.create(
            location: "#{self.class.name}#process",
            message: 'Transfer validation failed',
            data: errors,
            source: transfer
          )
          raise Transfers::ProcessingError,
                errors.flat_map(&:values).to_sentence
        end
        transfer.update(status: 'submitting')
        astra_response.success? ? handle_astra_success : handle_astra_error
        transfer.reload
      end

      def astra_creator
        @astra_creator ||= ::Astra::Routines::Creator.new(transfer:)
      end

      private

      def validate_zeta_card
        card = account.astra_debit_card_for(user: transfer.creator)
        if card.blank?
          msg =
            "We were unable to send funds using your Zeta debit card. Verify your virtual card's status, and try again later."
          @errors << { card: msg }
          cancel!(msg:)
          return false
        end
        return if card.registered_in_astra?

        registrar = ::Cards::RegisterInAstra.new(card:)
        registrar.process
        return unless registrar.errors.present?

        @errors += registrar.errors
        cancel!(
          msg: "We were unable to send funds using your Zeta debit card. Verify your virtual card's status, and try again later."
        )
        raise Transfers::ProcessingError,
              "We were unable to send funds using your Zeta debit card. Verify your virtual card's status, and try again later."
      end

      def counterparty
        @counterparty ||=
          if transfer.from.is_a?(Counterparty) && transfer.from.astra?
            transfer.from
          elsif transfer.to.is_a?(Counterparty) && transfer.to.astra?
            transfer.to
          else
            ErrorLog.create(
              location: "#{self.class.name}#counterparty",
              message: 'No Astra counterparty found for Astra transfer',
              data: {
                to_type: transfer.to_type,
                to_id: transfer.to_id,
                from_type: transfer.from_type,
                from_id: transfer.from_id
              },
              source: transfer
            )
            @errors << {
              counterparty:
                'Cannot process an instant transfer without a valid linked card.'
            }
          end
      end

      def astra_response
        return @astra_response if @astra_response

        astra_creator.process
        if astra_creator.errors.present?
          @errors = errors.concat(astra_creator.errors).uniq { |e| e[:message] }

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

        if HiddenTemple::Client.online?
          HiddenTemple::AstraDeposit.new(transfer:).create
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

        ErrorLog.create(
          location: "#{self.class.name}#handle_astra_error",
          message: 'AstraRoutine could not be created',
          data: astra_response.data.to_h,
          source: transfer
        )

        @canceler =
          Transfers::Canceler.new(
            transfer:,
            by_user: false,
            reason:
              "We were unable to send funds using your Zeta debit card. Verify your virtual card's status, and try again later."
          )
        canceler.process
        if transfer.reload.status != 'canceled'
          Canary::Escalations::Sre.notify(
            'Astra transfer cancelation failed - please rectify immediately.',
            { transfer_id: transfer.id }
          )
        end
        raise Transfers::ProcessingError,
              "We were unable to send funds using your Zeta debit card. Verify your virtual card's status, and try again later."
      end
    end
  end
end
