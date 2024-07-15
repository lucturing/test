module Mutations
  class CreateCompanionIdentity < BaseMutation
    description 'Validates a companions email & phone and provides an identity id'

    argument :email, String, required: true
    argument :phone_number, String, required: true

    field :identity_id,
          String,
          null: true,
          description: 'The identity id usable for tokenization.'
    field :errors, [Types::ErrorType], null: true

    def resolve(email:, phone_number:)
      unless current_user
        return(
          OpenStruct.new(
            identity_id: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      finder =
        Companions::IdentityFinder.new(email: email, phone_number: phone_number)
      finder.process
      identity = finder.identity

      if finder.errors.present?
        return(
          OpenStruct.new(
            identity_id: nil,
            errors: service_errors(finder.errors)
          )
        )
      end

      if identity&.id
        return OpenStruct.new(identity_id: identity.id, errors: [])
      end

      identity =
        Heimdall::User.create(
          data: {
            email: email,
            phone_number: phone_number,
            no_login: true
          }
        )&.data

      if identity&.id
        OpenStruct.new(identity_id: identity.id, errors: [])
      else
        OpenStruct.new(
          identity_id: nil,
          errors: [
            error_response(
              'email',
              'Sorry, we were unable to setup this companion. Please contact your Concierge.'
            )
          ]
        )
      end
    end
  end
end
