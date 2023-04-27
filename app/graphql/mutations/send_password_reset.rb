module Mutations
  class SendPasswordReset < BaseMutation
    description 'When provided valid email, sends instructions for how to reset password'

    argument :email, String, required: true
    argument :identity_verification, Boolean, required: false

    # This should _always_ return ok: true so users of this mutation can't figure
    # out which email addresses we have on file
    field :ok, Boolean, null: false
    field :universal_id, String, null: true
    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true

    def resolve(email:, identity_verification: false)
      user = ::User.find_by(email: email.downcase.gsub(/\s/, ''))
      unless user
        return(
          OpenStruct.new(login_unlocks_at: nil, ok: true, universal_id: nil)
        )
      end

      if user.login_locked?
        return(
          OpenStruct.new(
            ok: false,
            login_unlocks_at: user.login_unlocks_at,
            universal_id: nil
          )
        )
      end

      user.update(reset_password_code: rand(100_000..999_999))

      UserMailer.reset_password(user: user).deliver unless identity_verification

      OpenStruct.new(
        login_unlocks_at: nil,
        ok: true,
        universal_id: user.identity_id
      )
    end
  end
end
