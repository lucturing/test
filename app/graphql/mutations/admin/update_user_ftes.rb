module Mutations
  module Admin
    class UpdateUserFtes < BaseMutation
      graphql_name 'AdminUpdateUserFtes'

      argument :user_id, ID, required: true
      argument :seen_ftes, [String], required: true

      field :user, Types::AdminUserType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(user_id:, seen_ftes:)
        unless current_admin
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        user = User.find_by(id: user_id)
        if user.blank?
          return OpenStruct.new(
            user: nil,
            errors: [
              error_response('user', 'could not be found')
            ]
          )
        end

        if user.update(seen_ftes:)
          OpenStruct.new(user:, errors: [])
        else
          OpenStruct.new(user: nil, errors: model_errors(user))
        end
      end
    end
  end
end
