module Mutations
  module Admin
    class CreateInternalAdjustment < BaseMutation
      description 'Allows for an adjustment to the ledger'
      argument :id,
               ID,
               required: true,
               description:
                 'The account id the internal adjustment is linked to'
      argument :amount_in_cents,
               Integer,
               required: true,
               description: 'The amount to use for the internal adjustment'
      argument :direction,
               String,
               required: true,
               description:
                 'Indicates if the adjustment should be a debit or credit'

      field :ok,
            Boolean,
            null: true,
            description: 'Whether it completed successfully'
      field :errors,
            [Types::ErrorType],
            null: true,
            description: 'Any errors from reverting'

      def resolve(id:, amount_in_cents:, direction:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = Account.find_by(id: id)
        unless account
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('account', 'could not be found')]
            )
          )
        end

        internal_account = InteralAccount.fees_account

        if direction == 'credit'
          to = internal_account
          source = internal_account
          from = account
        elsif direction == 'debit'
          to = account
          source = account
          from = internal_account
        end

        ia =
          InternalAdjustment.create(
            creator: current_admin,
            from: from,
            to: to,
            code: 'fee',
            amount_in_cents: amount_in_cents,
            source: source,
            idempotency_key:
              "internal-adjustment-#{account.id}-#{direction}-#{Date.current}"
          )

        if (ia.process)
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [error_response('adjustment', 'could not be processed')]
          )
        end
      end
    end
  end
end
