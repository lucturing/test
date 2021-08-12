module Mutations
  class SendPasswordReset < BaseMutation
    description 'When provided valid email, sends instructions for how to reset password'

    argument :email, String, required: true
    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true

    # This should _always_ return ok: true so users of this mutation can't figure
    # out which email addresses we have on file
    field :ok, Boolean, null: false

    def resolve(email:)
      pfm_user = ::PfmUser.find_by(email: email.downcase.gsub(/\s/, ''))
      return response if pfm_user.blank?
      if pfm_user.user&.login_locked?
        return(
          OpenStruct.new(
            ok: false,
            login_unlocks_at: pfm_user.user.login_unlocks_at
          )
        )
      end

      pfm_user.update(reset_password_token: rand(100_000..999_999))

      UserMailer.reset_password(pfm_user: pfm_user).deliver
      response
    rescue StandardError
      response
    end

    def response
      OpenStruct.new(login_unlocks_at: nil, ok: true)
    end
  end
end
