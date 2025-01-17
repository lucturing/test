module Transfers
  module Handlers
    class AstraAccountToCard < CounterpartyBase
      include Transfers::ProcessingHelpers::AstraCounterparty

      attr_reader :astra_creator, :canceler

      def process
        unless ::Astra::Utils.tp_counterparty_id.present?
          cancel!(msg: 'Currently, transfers with Astra are not enabled.')
          raise Transfers::ProcessingError, 'No counterparty id for Astra'
        end

        validate_counterparty
        validate_counterparty_blacklist
        validate_amount_and_limit

        transfer.update(status: 'submitting')

        if tp_response.success? && tp_response.data.id
          handle_tp_success
          if astra_response.success? && astra_response.data.id
            handle_astra_success
          else
            handle_astra_error
          end
        else
          handle_tp_error
        end

        transfer
      end

      def tp_response
        @tp_response ||=
          transfer.vault_client.ach_api.create(
            params: tp_create_params,
            idempotency_key: transfer.idempotency_key
          )
      end

      def astra_response
        return @astra_response if @astra_response

        @astra_creator ||= ::Astra::Routines::Creator.new(transfer:)
        astra_creator.process
        unless astra_creator.errors.empty?
          return(
            OpenStruct.new(
              'success?' => false,
              :data => OpenStruct.new(errors: astra_creator.errors)
            )
          )
        end
        @astra_response = astra_creator.response
      end

      def tp_create_params
        {
          account_id: account.tp_id,
          amount: amount_in_dollars,
          counterparty_id: ::Astra::Utils.tp_counterparty_id,
          direction: transfer.direction,
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: Transfer::SAMEDAY_SERVICE,
          userdata:
            if ENV['SERVER_ENV'] == 'production'
              nil
            else
              { manual: true, scheduled_settlement: 0 }
            end
        }.compact
      end

      def handle_tp_success
        return unless tp_response.success? && tp_response.data.id

        transfer.update(
          status: tp_response.data.status,
          tp_id: tp_response.data.id,
          scheduled_settlement: tp_response.data.scheduled_settlement,
          effective_date: tp_response.data.effective_date,
          processed_at: Time.current
        )

        ht = HiddenTemple::Ach.new(transfer:)
        ht.create if ht.online?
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

      def handle_tp_error
        return false if tp_response.data.id

        if tp_response.status == 202
          Canary::Escalations::Sre.notify(
            'Transfer received duplicate idempotency in processing. Please reconcile.',
            { transfer_id: transfer.id }
          )
        elsif tp_response.status == 429
          # we're getting rate limited
          raise Transfers::WillRetryProcessingError, 'enqueue for retry'
        elsif tp_response.status == 500
          if tp_response.data&.error&.downcase&.include?('internal error')
            # in this case, TP is having troubles keeping up with load. retry
            # until it completes.
            ErrorLog.create(
              location: "#{self.class.name}#handle_tp_response",
              message: 'ACH could not be submitted - retrying',
              data: tp_response,
              source: transfer
            )
            raise Transfers::WillRetryProcessingError, 'enqueue for retry'
          else
            ErrorLog.create(
              location: "#{self.class.name}#handle_tp_response",
              message: 'ACH could not be submitted',
              data: tp_response,
              source: transfer
            )
            raise Transfers::ProcessingError,
                  "ACH could not be submitted - #{tp_response.to_h}"
          end
        elsif tp_response.status == 400 &&
              tp_response.data&.error&.match?(
                /amount must not exceed.+available balance/
              )
          cancel!(msg: 'insufficient funds', nsf: true)
          raise(
            Transfers::ProcessingError,
            "Cannot send Transfer #{transfer.id}; due to insufficient funds"
          )
        elsif tp_response.status == 400 &&
              (
                tp_response.data&.error&.downcase&.include?(
                  'ach matches the counterparty'
                ) ||
                  tp_response.data&.error&.downcase&.include?(
                    'originating account identical to counterparty'
                  )
              )
          cancel!(msg: "Transfers can't be from and to the same account")
          raise Transfers::ProcessingError, 'ACH could not be submitted'
        else
          ErrorLog.create(
            location: "#{self.class.name}#handle_tp_response",
            message: 'ACH could not be submitted - will retry',
            data: tp_response,
            source: transfer
          )

          # re-enqueue b/c of a potential timeout
          raise Transfers::WillRetryProcessingError, 'enqueue for retry'
        end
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
            reason: 'Failed to transfer with Astra'
          )
        canceler.process
        return unless transfer.reload.status != 'canceled'

        Canary::Escalations::Sre.notify(
          'TP transfer cancelation failed - please rectify immediately.',
          { transfer_id: transfer.id }
        )
      end
    end
  end
end
