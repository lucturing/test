module Mutations
  class Login < BaseMutation
    description 'Logs in a user'

    argument :email, String, required: true
    argument :password, String, required: true
    argument :platform, Boolean, required: false
    argument :global_tracking_id, String, required: false

    field :token, String, null: true
    field :global_tracking_id, String, null: true

    field :errors, [Types::ErrorType], null: false

    def resolve(email:, password:, platform: 'web', global_tracking_id: nil)
      return unless email.present? && password.present?

      pfm_user = PfmUser.find_by(email: email.downcase)
      return invalid_creds unless pfm_user
      return invalid_creds unless pfm_user.valid_password?(password)

      user = pfm_user.user
      return {
        token: nil,
        errors: [error_response('user', 'needs to signup')]
      } unless user

      if user.reportable_identity.nil?
        user.track_event(event: 'user-created', event_at: user.created_at)
        user.reload
      end

      if global_tracking_id
        duplicate = Reportable::Identity.find_by(global_id: global_tracking_id)
        Reportable::MergeIdentitiesJob.perform_later(
          user_id: user.id,
          to_merge_id: duplicate.id
        ) if duplicate && duplicate.id != user.reportable_identity.id
      end

      return {
        token: pfm_user.auth_token,
        errors: [],
        global_tracking_id: user.global_tracking_id
      }
    end

    def invalid_creds
      {
        token: nil,
        errors: [error_response('password', 'Incorrect email or password')]
      }
    end
  end
end
