module Mutations
  class Login < BaseMutation
    description 'Logs in a user'

    argument :email, String, required: true
    argument :password, String, required: true
    argument :platform, String, required: false
    argument :global_tracking_id, String, required: false

    field :token, String, null: true
    field :global_tracking_id, String, null: true
    field :user, Types::UserType, null: true
    field :new_user, Boolean, null: true

    field :errors, [Types::ErrorType], null: false

    def resolve(email:, password:, platform: 'mobile', global_tracking_id: nil)
      return unless email.present? && password.present?

      pfm_user = PfmUser.find_by(email: email.downcase)
      return OpenStruct.new(
        {
          user: nil,
          token: nil,
          errors: [error_response('password', 'Incorrect email or password')],
          new_user: false
        }
      ) unless pfm_user && pfm_user.valid_password?(password)

      new_user = false
      user = pfm_user.user
      if !user
        new_user = true
        user = User.create(pfm_user: pfm_user)
      end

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
        user: user,
        token: pfm_user.auth_token,
        errors: [],
        global_tracking_id: user.global_tracking_id,
        new_user: new_user
      }
    end

    def invalid_creds

    end
  end
end
