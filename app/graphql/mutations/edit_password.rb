module Mutations
  class EditPassword < BaseMutation
    description 'Allows a user to change their password'

    argument :password, String, required: true
    argument :new_password, String, required: true

    field :status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(password:, new_password:)
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('user', 'must be logged in')]
      ) unless current_user
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('password', 'cannot be empty')]
      ) unless password.present?
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('new_password', 'cannot be empty')]
      ) unless new_password.present?

      pfm_user = current_user.pfm_user
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('password', 'is incorrect')]
       ) unless pfm_user.valid_password?(password)

      if pfm_user.update(password: new_password)
        UserMailer.profile_changed(user: pfm_user.user, fields: ['password']).deliver
        return OpenStruct.new(
          status: 'ok',
          errors: []
        )
      else
        return OpenStruct.new(
          status: 'error',
          errors: model_errors(pfm_user)
        )
      end
    end
  end
end