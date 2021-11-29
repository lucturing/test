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
               required: false,
               description: 'The amount to use for the internal adjustment'

      field :ok,
            Boolean,
            null: true,
            description: 'Whether it completed successfully'
      field :errors,
            [Types::ErrorType],
            null: true,
            description: 'Any errors from reverting'

      def resolve(id:)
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
      end
    end
  end
end
