module Transfers
  module Handlers
    class InternalAch < Base
      include ApplicationHelper
      attr_reader :response

      def process
        validate_transfer
        validate_origin_and_destination
        validate_permissions
        submit_to_tp
        handle_response
        submit_to_hidden_temple if HiddenTemple::Client.online?
        transfer
      end

      def create_params
        @create_params ||=
          {
            account_id: from.external_id,
            amount: amount_in_dollars,
            counterparty_id: counterparty_token,
            direction: transfer.direction,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: 'sameday' # always sameday for now
          }
      end

      private

      def handle_response
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            processed_at: Time.current
          )
        else
          case response.status
          when 202
            SlackNotifier.send(
              "[ZJC] Transfer ##{
                transfer.id
              } processing returned idempotency check. Please notify Kevin to reconcile.",
              eng: ENV['SERVER_ENV'] != 'production'
            )
          when 500
            ErrorLog.create(
              location: "#{self.class.name}#handle_response",
              message: 'ACH could not be submitted',
              data: response,
              source: transfer
            )
            raise Transfers::ProcessingError.new(
                    "ACH could not be submitted - #{response.to_h}"
                  )
          else
            ErrorLog.create(
              location: "#{self.class.name}#handle_response",
              message: 'ACH could not be submitted - will retry',
              data: response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end

      def submit_to_hidden_temple
        HiddenTemple::Ach.new(transfer: transfer).create
        transfer.update(status: 'sent')
      end

      def submit_to_tp
        transfer.update(status: 'submitting')

        @response =
          transfer.vault_client.ach_api.create(
            params: create_params,
            idempotency_key: transfer.idempotency_key
          )
      end

      def counterparty_token
        to
          .internal_counterparty
          .external_key_for(client: from.bank_client)
          &.token
      end

      def validate_transfer
        if transfer.processed_at.present?
          raise(
            Transfers::ProcessingError,
            "Transfer #{transfer.id} has already been processed"
          )
        end

        if !transfer.internal_ach?
          raise(
            Transfers::ProcessingError,
            "Transfer #{transfer.id} is not an internal ach"
          )
        end
      end

      def validate_origin_and_destination
        unless from.is_a?(Account)
          cancel!(msg: 'invalid from_type')
          raise(Transfers::ProcessingError, "'from' must be an Account")
        end

        unless to.is_a?(Account)
          cancel!(msg: 'invalid to_type')
          raise(Transfers::ProcessingError, "'to' must be an Account")
        end

        if from.bank_client == to.bank_client
          cancel!(msg: 'invalid transfer provider')
          raise(
            Transfers::ProcessingError,
            'use ZETA_BOOK for funds transfer in the same bank client'
          )
        end

        if !to.internal_counterparty
          msg =
            "no internal counterparty exists for destination account #{to.id}"
          cancel!(msg: msg)
          raise(Transfers::ProcessingError, msg)
        end

        if from.demo? || to.demo?
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise(
            Transfers::ProcessingError,
            'Demo accounts cannot transfer funds'
          )
        end
      end

      def validate_permissions
        return if transfer.source_ownership_overrider.is_a?(Admin)

        # for now, we're just going to check that the transfer creator has
        # access to both accounts. In the future, this will need to support
        # other permissions checks to allow for cross-owner book transfers
        user_account_ids = transfer.creator.accounts.map(&:external_id)

        unless [from.external_id, to.external_id].all? do |id|
                 user_account_ids.include?(id)
               end
          msg =
            'transfer creator does not have permission to transfer between those accounts'
          cancel!(msg: msg)
          raise(Transfers::ProcessingError, msg)
        end
      end
    end
  end
end
