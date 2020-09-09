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
    field :pending_invitation_token, String, null: true

    field :errors, [Types::ErrorType], null: false

    def resolve(email:, password:, platform: 'mobile', global_tracking_id: nil)
      return unless email.present? && password.present?

      pfm_user = PfmUser.find_by(email: email.downcase)
      unless pfm_user && pfm_user.valid_password?(password)
        return(
          OpenStruct.new(
            {
              user: nil,
              token: nil,
              errors: [
                error_response('password', 'Incorrect email or password')
              ],
              new_user: false,
              pending_invitation_token: nil
            }
          )
        )
      end

      new_user = false
      user = pfm_user.user

      if !user
        pending_invitation = Invitation.find_by(email: email)
        if pending_invitation
          return(
            {
              user: nil,
              token: pfm_user.auth_token,
              errors: [],
              pending_invitation_token: pending_invitation.claim_token,
              new_user: false
            }
          )
        end
        new_user = true
        user = User.create(pfm_user: pfm_user)
      end

      if user.reload.reportable_identity.nil?
        user.track_event(event: 'user-created', event_at: user.created_at)
        user.reload
      end
      if global_tracking_id
        duplicate = PfmIdentity.find_by(global_id: global_tracking_id)
        if duplicate && duplicate.id != user.reportable_identity.id
          Reportable::MergeIdentitiesJob.perform_later(
            user_id: user.id, to_merge_id: duplicate.id
          )
        end
      end

      return(
        {
          user: user,
          token: pfm_user.auth_token,
          errors: [],
          global_tracking_id: user.global_tracking_id,
          new_user: new_user,
          pending_invitation_token: nil
        }
      )
    end
  end
end
