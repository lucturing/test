module Mutations
  module Admin
    class AdminDeleteInvitation < BaseMutation
      description 'Archives an invitation'

      argument :id, String, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        is_production = ENV.fetch('SERVER_ENV', 'production') == 'production'
        invitation =
          if is_production
            Invitation.unclaimed.not_deleted.not_expired.find_by(id: id)
          else
            # Allow admins to delete invitations that are not yet fully claimed for testing purposes
            # NOTE: If we allow admins to delete invitations that are already claimed
            # in production, we need to disallow the invitee from joining the account
            # the invitation was sent for.
            Invitation.not_full_claimed.not_deleted.not_expired.find_by(id: id)
          end

        unless invitation
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if invitation.update(deleted_at: Time.current, deleter: current_admin)
          invitation
            .account
            .users
            .map do |user|
              InvitationMailer.additional_owner_revoked(user, invitation)
                .deliver
            end
          return OpenStruct.new(ok: true, errors: [])
        else
          return OpenStruct.new(ok: false, errors: [model_errors(invitation)])
        end
      end
    end
  end
end
