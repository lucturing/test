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
      pfm_user = PfmUser.find_by(universal_id: universal_id)
      unless pfm_user.present?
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

      user = pfm_user&.user

      unless user.profile.present?
        return(
          OpenStruct.new(
            user: nil,
            email: nil,
            temp_pass: nil,
            login_unlocks_at: nil,
            login_locked: nil,
            remaining_login_attempts: nil,
            errors: [error_response('profile', 'not found')],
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

      if user.profile.date_of_birth == date_of_birth
        temp_pass = SecureRandom.hex
        pfm_user.update(password: temp_pass)

        OpenStruct.new(
          user: user,
          email: pfm_user.email,
          temp_pass: temp_pass,
          login_unlocks_at: user&.login_unlocks_at,
          login_locked: user&.login_locked?,
          remaining_login_attempts: user&.remaining_login_attempts,
          errors: [],
          auth_token: pfm_user.auth_token
        )
      else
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
end
