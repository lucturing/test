module Mutations
  class VerifySecureReentry < BaseMutation
    description 'Verifies the ssn token and date of birth of a user to allow secure pass reseting'

    argument :date_of_birth, GraphQL::Types::ISO8601Date, required: true
    argument :ssn_token, String, required: true
    argument :universal_id, String, required: true

    field :temp_pass, String, null: true
    field :auth_token, String, null: true
    field :user, Types::UserType, null: true
    field :email, String, null: true

    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true
    field :login_locked, Boolean, null: true
    field :remaining_login_attempts, Integer, null: true

    field :errors, [Types::ErrorType], null: true

    def resolve(date_of_birth:, ssn_token:, universal_id:)
      user = User.find_by(identity_id: universal_id)
      unless user.present?
        return(
          OpenStruct.new(
            user: nil,
            email: nil,
            temp_pass: nil,
            login_unlocks_at: nil,
            login_locked: nil,
            remaining_login_attempts: nil,
            errors: [error_response('universal_id', 'is not valid')],
            auth_token: nil
          )
        )
      end

      unless user.profile.ssn_token == ssn_token
        #immediately release the ssn token from strac if it is incorrect
        # keep the error ambigious enough to prevent reverse engineering of the ssn
        return(
          OpenStruct.new(
            user: nil,
            email: nil,
            temp_pass: nil,
            login_unlocks_at: nil,
            login_locked: nil,
            remaining_login_attempts: nil,
            errors: [error_response('credentials', 'are not valid')]
          )
        )
      end

      temp_pass = SecureRandom.hex

      if user.profile.date_of_birth == date_of_birth
        response =
          Heimdall::User.update(
            id: user.identity_id,
            data: {
              password: temp_pass
            }
          )

        if response&.data&.id
          return(
            OpenStruct.new(
              user: user,
              email: user.email,
              temp_pass: temp_pass,
              login_unlocks_at: user&.login_unlocks_at,
              login_locked: user&.login_locked?,
              remaining_login_attempts: user&.remaining_login_attempts,
              errors: [],
              auth_token: user.auth_token
            )
          )
        end
      end
      error
    end
    def error
      OpenStruct.new(
        user: nil,
        email: nil,
        temp_pass: nil,
        login_unlocks_at: nil,
        login_locked: nil,
        remaining_login_attempts: nil,
        errors: [error_response('credentials', 'are not valid')],
        auth_token: nil
      )
    end
  end
end
