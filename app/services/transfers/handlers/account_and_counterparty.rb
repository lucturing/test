module Transfers
  module Handlers
    class AccountAndCounterparty < Base
      def counterparty
        @counterparty ||=
          if from.is_a?(Counterparty)
            from
          elsif to.is_a?(Counterparty)
            to
          end
      end

      def account
        @account ||=
          if from.is_a?(Account)
            from
          elsif to.is_a?(Account)
            to
          end
      end

      def counterparty_token
        counterparty.external_key_for(client: account.bank_client)&.token
      end

      def validate_transfer
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} has already been processed"
                )
        end
        unless from.class.to_s.in?(%w[Counterparty Account])
          cancel!(msg: 'invalid from_type')
          raise Transfers::ProcessingError.new(
                  "'from' must be an Account or a Counterparty"
                )
        end

        unless to.class.to_s.in?(%w[Counterparty Account])
          cancel!(msg: 'invalid to_type')
          raise Transfers::ProcessingError.new(
                  "'to' must be an Account or a Counterparty"
                )
        end
        if (from.is_a?(Account) && from.demo?) ||
             (to.is_a?(Account) && to.demo?)
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end
      end

      def validate_counterparty
        unless counterparty && counterparty_token.present?
          cancel!(msg: 'counterparty not registered with TP')
          msg =
            "Counterparty #{
              counterparty&.id
            } must be registered in TP to process Transfer #{transfer.id}"
          ErrorLog.create(
            location:
              'Transfers::Handlers::AccountAndCounterparty#validate_counterparty',
            message: msg,
            source: transfer
          )
          raise Transfers::ProcessingError.new(msg)
        end
      end

      def process
        validate_transfer
        validate_counterparty
        transfer.update(status: 'submitting')
        handle_response(
          transfer.vault_client.ach_api.create(
            params: create_params,
            idempotency_key: transfer.idempotency_key
          )
        )
        ht = HiddenTemple::Ach.new(transfer: transfer)
        if ht.online?
          ht.create
          transfer.update(status: 'sent')
        end

        transfer
      end

      def handle_response(response)
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            processed_at: Time.now.utc
          )
        else
          if response.status == 202
            SlackNotifier.send(
              "[ZJC] Transfer ##{
                transfer.id
              } processing returned idempotency check. Please notify Kevin to reconcile.",
              eng: true
            )
          elsif response.status == 500
            ErrorLog.create(
              location:
                'Transfers::Handlers::AccountAndCounterparty#handle_response',
              message: 'ACH could not be submitted',
              data: response,
              source: transfer
            )
            raise Transfers::ProcessingError.new(
                    "ACH could not be submitted - #{response.to_h}"
                  )
          elsif response.status == 403 &&
                response.data&.error&.downcase&.include?(
                  'ach matches the counterparty'
                )
            cancel!(msg: "Transfers can't be from and to the same account")
            raise Transfers::ProcessingError.new('ACH could not be submitted')
          else
            ErrorLog.create(
              location:
                'Transfers::Handlers::AccountAndCounterparty#handle_response',
              message: 'ACH could not be submitted - will retry',
              data: response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end

      def create_params
        if from.is_a?(Account)
          {
            account_id: from.tp_id,
            amount: amount_in_dollars,
            counterparty_id: counterparty_token,
            direction: transfer.direction,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: service
          }
        elsif to.is_a?(Account)
          {
            account_id: to.tp_id,
            amount: amount_in_dollars,
            counterparty_id: counterparty_token,
            direction: transfer.direction,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: service
          }
        else
          raise Transfers::ProcessingError.new(
                  "Unable to process Transfer #{transfer.id}"
                )
        end
      end
    end
  end
end
