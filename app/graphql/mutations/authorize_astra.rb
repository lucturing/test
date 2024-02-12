module Mutations
  class AuthorizeAstra < BaseMutation
    description 'Used to authorize a user with Astra. This will create a user intent if one does not exist and obtain an access token.'

    field :access_token, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            access_token: nil,
            errors: service_errors([{ message: 'User must be signed in' }])
          )
        )
      end
      authorizer = Astra::Authorizer.new(user: current_user)
      authorizer.authorize

      if authorizer.errors.present?
        return(
          OpenStruct.new(
            access_token: nil,
            errors: service_errors(authorizer.errors)
          )
        )
      else
        return(
          OpenStruct.new(
            access_token: authorizer.user.astra_access_token,
            errors: []
          )
        )
      end
    end
  end
end
