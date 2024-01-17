module Mutations
  class AuthorizeAstra < BaseMutation
    description 'Used to authorize an Astra user intent with a verification code.'

    argument :code, String, required: true

    field :access_token, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(code:)
      unless current_user
        return(
          OpenStruct.new(
            access_token: nil,
            errors: service_errors([{ message: 'User must be signed in' }])
          )
        )
      end

      unless current_user.astra_user_intent_id.present?
        return(
          OpenStruct.new(
            access_token: nil,
            errors:
              service_errors([{ message: 'User has not registered intent.' }])
          )
        )
      end

      authorizer =
        Astra::UserIntents::Authorizer.new(user: current_user, code: code)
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
