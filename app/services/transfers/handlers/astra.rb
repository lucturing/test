module Transfers
  module Handlers
    class Astra < CounterpartyBase
      include Transfers::ProcessingHelpers::AstraCounterparty

      def process
        unless Astra::Utils.tp_counterparty_id.present?
          cancel!(msg: 'Currently, transfers with Astra are not enabled.')
          raise Transfers::ProcessingError.new('No counterparty id for Astra')
        end

        validate_counterparty
        validate_counterparty_blacklist

        transfer.update(status: 'submitting')

        handle_tp_response

        ht = HiddenTemple::Ach.new(transfer: transfer)
        if ht.online?
          ht.create
          transfer.update(status: 'sent')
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

      def tp_create_params
        {
          account_id: account.tp_id,
          amount: amount_in_dollars,
          counterparty_id: Astra::Utils.tp_counterparty_id,
          direction: transfer.direction,
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: Transfer::STANDARD_SERVICE, # we send standard for TP
          userdata:
            if ENV['SERVER_ENV'] == 'production'
              nil
            else
              { manual: true, scheduled_settlement: 0 }
            end
        }.compact
      end

      def handle_tp_response
        if tp_response.success? && tp_response.data.id
          transfer.update(
            status: tp_response.data.status,
            tp_id: tp_response.data.id,
            scheduled_settlement: tp_response.data.scheduled_settlement,
            effective_date: tp_response.data.effective_date,
            processed_at: Time.current
          )
          handle_post
        else
          if tp_response.status == 202
            Canary::Escalations::Sre.notify(
              'Transfer received duplicate idempotency in processing. Please reconcile.',
              { transfer_id: transfer.id }
            )
          elsif tp_response.status == 429
            # we're getting rate limited
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          elsif tp_response.status == 500
            if tp_response.data&.error&.downcase&.include?('internal error')
              # in this case, TP is having troubles keeping up with load. retry
              # until it completes.
              ErrorLog.create(
                location: 'Transfers::Handlers::Ach#handle_tp_response',
                message: 'ACH could not be submitted - retrying',
                data: tp_response,
                source: transfer
              )
              raise Transfers::WillRetryProcessingError.new('enqueue for retry')
            else
              ErrorLog.create(
                location: 'Transfers::Handlers::Ach#handle_tp_response',
                message: 'ACH could not be submitted',
                data: tp_response,
                source: transfer
              )
              raise Transfers::ProcessingError.new(
                      "ACH could not be submitted - #{tp_response.to_h}"
                    )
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
            raise Transfers::ProcessingError.new('ACH could not be submitted')
          else
            ErrorLog.create(
              location: 'Transfers::Handlers::Ach#handle_tp_response',
              message: 'ACH could not be submitted - will retry',
              data: tp_response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end
    end
  end
end
