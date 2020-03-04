module Mutations
  class VerifyUser < BaseMutation
    description 'Edit an authorization pin code for the logged in user'

    argument :code, Int, required: true

    field :ok, Int, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(code:)
      return OpenStruct.new(
        ok: false,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      if current_user.verification_code == code
        current_user.update(verified_at: Time.now.utc, verification_code: nil)
        return OpenStruct.new(
          ok: true,
          errors: []
        )
      else
        return OpenStruct.new(
          ok: false,
          errors: [error_response('code', 'is not valid')]
        )
      end
    end
  end
end