module Mutations
  module Admin
    class CreateLimitRestriction < BaseMutation
      argument :limited_object_id,
               String,
               required: true,
               description: 'The ID of the object the limit is being applied to'

      argument :limited_object_type,
               String,
               required: true,
               description: 'The type of object the limit is being applied to'

      argument :limit_type,
               String,
               required: true,
               description: 'The type of limit being applied'

      argument :amount_in_cents,
               Integer,
               required: true,
               description: 'The amount of the limit in cents'

      argument :period,
               String,
               required: true,
               description: 'The time frame the limit is in effect'

      argument :activate_on,
               GraphQL::Types::ISO8601Date,
               required: true,
               description: 'Date of activation for the limit'

      argument :deactivate_on,
               GraphQL::Types::ISO8601Date,
               required: false,
               description: 'Date of deactivation for the limit'

      argument :creator_notes,
               String,
               required: false,
               description: 'Note why this limit exists'

      field :limit_restriction, Types::LimitRestrictionType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        limited_object_id:,
        limited_object_type:,
        limit_type:,
        amount_in_cents:,
        period:,
        activate_on:,
        creator_notes:,
        deactivate_on: nil
      )
        return(
          OpenStruct.new(
            limit_restriction: nil,
            errors: [
              error_response(
                'admin',
                'This endpoint is no longer in use. Just need simon to update jarvis.'
              )
            ]
          )
        )
      end
    end
  end
end
