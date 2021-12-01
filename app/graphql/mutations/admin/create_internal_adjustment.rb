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

      field :internal_adjustment,
            Types::InternalAdjustmentType,
            null: true,
            description: 'The newly created internal adjustment'
      field :errors,
            [Types::ErrorType],
            null: true,
            description: 'Any errors from reverting'

      def resolve(id:, amount_in_cents:, direction:)
        unless current_admin
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = ::Account.find_by(id: id)
        unless account
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('account', 'could not be found')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::CreateInternalAdjustment',
          params: {
            id: account.id,
            amount_in_cents: amount_in_cents,
            direction: direction
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        internal_account = ::InternalAccount.fees_account

        ia =
          InternalAdjustment.create(
            creator: current_admin,
            from: ::InternalAccount.fees_account,
            to: account,
            code: 'internal-adjustment',
            amount_in_cents: amount_in_cents,
            source: account,
            idempotency_key:
              "internal-adjustment-#{account.id}-#{direction}-#{Date.current}"
          )

        ia.process

        if (ia.errors.empty?)
          OpenStruct.new(internal_adjustment: ia, errors: [])
        else
          OpenStruct.new(
            internal_adjustment: nil,
            errors: [error_response('error', ia.errors)]
          )
        end
      end
    end
  end
end
