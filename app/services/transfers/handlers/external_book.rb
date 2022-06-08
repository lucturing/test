module Transfers
  module Handlers
    class ExternalBook < Base
      def from_account_id
        if from.is_a?(Account) || from.is_a?(InternalAccount)
          from.external_id
        else
          from.account.external_id
        end
      end

      def to_account_id
        if to.is_a?(Account) || to.is_a?(InternalAccount)
          to.external_id
        else
          to.account.external_id
        end
      end

      def validate_transfer
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} has already been processed"
                )
        end

        if !transfer.external_book?
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} is not an external book"
                )
        end

        unless [Subaccount, Account, InternalAccount].any? do |zeta_obj|
                 from.is_a?(zeta_obj)
               end
          cancel!(msg: 'invalid from_type')
          raise Transfers::ProcessingError.new(
                  "'from' must be an Account or a Subaccount or a InternalAccount"
                )
        end

        unless [Subaccount, Account, InternalAccount].any? do |zeta_obj|
                 to.is_a?(zeta_obj)
               end
          cancel!(msg: 'invalid to_type')
          raise Transfers::ProcessingError.new(
                  "'to' must be an Account or a Subaccount or a InternalAccount"
                )
        end

        if from.demo? || to.demo?
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end
      end

      def validate_external_book
        if from_account_id == to_account_id
          cancel!(msg: 'from and to are from the same account')
          raise Transfers::ProcessingError.new(
                  "'to' and 'from' are from the same account"
                )
        end
      end

      def validate_permissions
        return if transfer.source_ownership_overrider.is_a?(Admin)

        # for now, we're just going to check that the transfer creator has
        # access to both accounts. In the future, this will need to support
        # other permissions checks to allow for cross-owner book transfers
        user_account_ids = transfer.creator.accounts.map(&:external_id)
        from_is_allowed =
          from.is_a?(Account) && user_account_ids.include?(from_account_id)
        to_is_allowed = user_account_ids.include?(to_account_id)

        unless to_is_allowed && from_is_allowed
          cancel!(
            msg:
              'transfer creator does not have permission to transfer between those accounts'
          )
          raise Transfers::ProcessingError.new(
                  'transfer creator does not have permission to transfer between those accounts'
                )
        end
      end

      def process
        validate_transfer
        validate_external_book
        validate_permissions
        transfer.update(status: 'submitting')
        handle_response(
          transfer.vault_client.book_api.create(
            params: create_params,
            idempotency_key: transfer.idempotency_key
          )
        )
        ht = HiddenTemple::Book.new(transfer: transfer)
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

      def create_params
        {
          from_account_id: from.external_id,
          to_account_id: to.external_id,
          amount: amount_in_dollars,
          description: ''
        }
      end
    end
  end
end
