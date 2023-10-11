module Transfers
  module Handlers
    class ExternalBook < Base
      include TransferrableLookup
      include ApplicationHelper

      def user
        # Needed for TransferrableLookup to check access permissions
        transfer.creator
      end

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

      def from_has_funds
        return true if from.is_a?(InternalAccount)
        from_balance_in_cents >= transfer.amount_in_cents
      end

      def from_balance_in_cents
        @from_balance_in_cents ||=
          if transfer.source.is_a?(AutomationInstance) && from.is_a?(Account)
            from.available_balance
          elsif from.is_a?(Account)
            bp = Accounts::BalancePresenter.new(account: from)
            if transfer.include_full_available_account_balance
              bp.balance
            else
              bp.available_checking_balance
            end
          elsif from.is_a?(Subaccount)
            from.balance_in_cents
          else
            0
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

        if from_account_id == to_account_id
          cancel!(msg: 'from and to are from the same account')
          raise Transfers::ProcessingError.new(
                  "'to' and 'from' are from the same account"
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

        if (from.is_a?(Account) && from.demo?) ||
             (to.is_a?(Account) && to.demo?)
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end

        unless from_has_funds
          cancel!(
            msg: 'insufficient funds',
            nsf: true,
            cancelation_code: Transfer::NSF_FAILED_CODE
          )
          raise Transfers::ProcessingError.new(
                  "#{from.nickname} balance is #{
                    cents_to_dollars_string(from_balance_in_cents)
                  }, and is not enough for this transfer."
                )
        end
      end

      def validate_permissions
        return if transfer.source_ownership_overrider.is_a?(Admin)

        # Permission checking for access to each item is handled in TransferrableLookup
        from_is_allowed =
          obj_for_type(
            type: transfer.from_type,
            id: transfer.from_id,
            direction: :from
          ).present?

        to_is_allowed =
          obj_for_type(
            type: transfer.to_type,
            id: transfer.to_id,
            direction: :to
          ).present?

        unless to_is_allowed && from_is_allowed
          msg =
            'Transfer creator does not have permission to transfer between those accounts'
          cancel!(msg: msg)
          raise Transfers::ProcessingError.new(msg)
        end
      end

      def process
        validate_transfer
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
            Canary::Escalations::Sre.notify(
              'Transfer returned idempotency check - please resolve',
              { location: "#{self}#handle_response", transfer_id: transfer.id }
            )
            raise Transfers::ProcessingError.new(
                    'Book ikey could not be double processed.'
                  )
          elsif response.status == 500
            ErrorLog.create(
              location: "#{self.class.name}#handle_response",
              message: 'Book could not be processed',
              data: response,
              source: transfer
            )
            raise Transfers::ProcessingError.new('Book could not be processed')
          elsif response.status == 403
            e = response.data.error.to_s.downcase
            if e.include?('account is closed')
              msg = 'Closed accounts cannot transfer funds.'
              cancel!(msg: msg, cancelation_code: Transfer::ACCOUNT_CLOSED_CODE)
              raise Transfers::ProcessingError.new(msg)
            else
              ErrorLog.create(
                location: "#{self.class.name}#handle_response",
                message: 'Book could not be processed',
                data: response,
                source: transfer
              )
            end
          else
            ErrorLog.create(
              location: "#{self.class.name}#handle_response",
              message: 'Book could not be processed - will retry',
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
          from_account_id: from_account_id,
          to_account_id: to_account_id,
          amount: amount_in_dollars,
          description: ''
        }
      end
    end
  end
end
