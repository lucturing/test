module Mutations
  class SendInvitationReminder < BaseMutation
    description 'Sends a reminder about the pending Zeta invitation'

    argument :send_now, Boolean, required: false

    field :errors, [Types::ErrorType], null: true
    field :invitation, Types::InvitationType, null: true
    field :ok, Boolean, null: false

    def resolve(send_now: false)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be logged in')],
            invitation: nil
          )
        )
      end

      inv = current_user.invitations.unclaimed.last

      unless inv
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('invitation', 'could not be found')],
            invitation: nil
          )
        )
      end

      if send_now
        Mailers::InvitationMailerJob.new.perform(id: inv.id)
      else
        inv.enqueue_delivery
      end
      OpenStruct.new(ok: true, errors: [], invitation: inv)
    end
  end
end
