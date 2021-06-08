module Mutations
  module Admin
    class CreateLimitRestriction < BaseMutation
      argument :user_id, ID, required: true
      argument :limited_object_id, String, required: true
      argument :limited_object_type, String, required: true
      argument :limit_type, String, required: true
      argument :amount_in_cents, Integer, required: true
      argument :period, String, required: true
      argument :activate_on, GraphQL::Types::ISO8601Date, required: true
      argument :deactivate_on, GraphQL::Types::ISO8601Date, required: false
      argument :creator_notes, String, required: false

      field :limit_restriction, Types::LimitRestrictionType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        user_id:,
        limited_object_id:,
        limited_object_type:,
        limit_type:,
        amount_in_cents:,
        period:,
        activate_on:,
        deactivate_on: nil,
        creator_notes: 'hi'
      )
        unless current_admin
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        creator = User.find_by(id: user_id)

        unless creator
          return(
            OpenStruct.new(
              limit_restriction: nil,
              errors: [error_response('id', 'not found')]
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
          Limits::Creator.new(
            creator: creator,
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
          limit_restriction: limit_creator.limit_restriction, errors: []
        )
      end
    end
  end
end
