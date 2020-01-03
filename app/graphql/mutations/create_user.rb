module Mutations
  class CreateUser < BaseMutation
    description 'Creates a Wasabi user and an authenticatable identity in Zeta'

    argument :email, String, required: true
    argument :password, String, required: true
    argument :global_id, String, required: false

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true
    field :auth_token, String, null: true

    def resolve(email:, password:, global_id: nil)
      errors = []
      # errors << error_response('user', 'cannot be currently signed in') if current_user
      errors << error_response('email', 'must be present') unless email.present?
      errors << error_response('password', 'must be present') unless password.present?

      # stop initial validation of email existence here as a protection mechanism to keep from errors
      return OpenStruct.new(user: nil, errors: errors, auth_token: nil) if errors.present?
      errors << error_response('email', 'is already taken') if PfmUser.exists?(email: email)
      return OpenStruct.new(user: nil, errors: errors, auth_token: nil) if errors.present?

      pfm_user = PfmUser.find_by(email: email)

      if !pfm_user
        pfm_user = PfmUser.new(
          email: email,
          password: password
        )
      end

      if pfm_user.save
        user = User.create(pfm_user_id: pfm_user.id)
        identity = Reportable::Identity.find_by(global_id: global_id)
        if identity && !identity.source_id.present?
          identity.update(source: pfm_user)
        end
        OpenStruct.new(user: user, errors: [], auth_token: pfm_user.auth_token)
      else
        OpenStruct.new(user: nil, errors: model_errors(pfm_user), auth_token: nil)
      end
    end
  end
end