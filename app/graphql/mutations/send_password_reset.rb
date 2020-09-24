module Mutations
  class SendPasswordReset < BaseMutation
    description 'When provided valid email, sends instructions for how to reset password'

    argument :email, String, required: true

    # This should _always_ return ok: true so users of this mutation can't figure
    # out which email addresses we have on file
    field :ok, Boolean, null: false

    def resolve(email:)
      pfm_user = ::PfmUser.find_by(email: email.gsub(/\s/, ''))
      return response unless pfm_user

      pfm_user.update(reset_password_token: rand(100_000..999_999))

      UserMailer.reset_password(pfm_user: pfm_user).deliver
      response
    rescue StandardError
      response
    end

    def response
      OpenStruct.new(ok: true)
    end
  end
end
