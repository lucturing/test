module Mutations
  module Admin
    class AdminEditLimitRestriction < BaseMutation
      argument :id,
               ID,
               required: true,
               description: 'The ID of the limit restriction being edited'

      argument :amount_in_cents,
               Integer,
               required: true,
               description: 'The amount of the limit in cents'

      argument :revert_on,
               GraphQL::Types::ISO8601Date,
               required: false,
               description:
                 'Date this change should revert to organic limit amounts'

      argument :note,
               String,
               required: false,
               description: 'Note why this limit exists'

      field :limit_restriction, Types::LimitRestrictionType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, amount_in_cents:, revert_on: nil, note:)
        unless current_admin
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        lr = LimitRestriction.find_by(id: id)
        unless lr
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if revert_on && revert_on <= Date.today
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [
                error_response('revert_on', 'cannot be on or before Today')
              ]
            )
          )
        end

        if amount_in_cents < 0
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [
                error_response('amount_in_cents', 'cannot be a negative number')
              ]
            )
          )
        end

        if lr.limited_object.is_a?(Card) &&
             amount_in_cents > LimitRestriction::CARD_MAX_LIMIT
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [
                error_response(
                  'amount_in_cents',
                  'Exceeds the maximum limit set by the bank.'
                )
              ]
            )
          )
        end

        updated =
          lr.update(
            amount_in_cents: amount_in_cents,
            revert_on: revert_on,
            admin_overrider: current_admin
          )

        if updated
          SystemLog.create(
            context: 'info',
            event: 'admin_limit_restriction_override',
            message: 'Admin override of a limit restriction',
            source: lr,
            data: {
              amount_in_cents: amount_in_cents,
              revert_on: revert_on,
              note: note
            },
            creator: current_admin
          )
          OpenStruct.new(limit_restriction: lr, errors: [])
        else
          OpenStruct.new(
            limit_restriction: lr,
            errors: [error_response('id', lr.errors.full_messages)]
          )
        end
      end
    end
  end
end
