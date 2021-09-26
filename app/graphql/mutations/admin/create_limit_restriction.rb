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
        unless current_admin
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        limited_object =
          limited_object_type.constantize.find_by(id: limited_object_id)

        unless limited_object
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('limited_object', 'not found')]
            )
          )
        end

        limit_creator =
          Limits::Upserter.new(
            creator: current_admin,
            params: {
              limited_object_id: limited_object_id,
              limited_object_type: limited_object_type,
              limit_type: limit_type,
              creator_notes: creator_notes,
              amount_in_cents: amount_in_cents,
              period: period,
              activate_on: activate_on,
              deactivate_on: deactivate_on
            }
          )

        limit_creator.create
        unless limit_creator.limit_restriction.persisted?
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('limit', 'could not be created')]
            )
          )
        end

        OpenStruct.new(
          limit_restriction: limit_creator.limit_restriction,
          errors: []
        )
      end
    end
  end
end
