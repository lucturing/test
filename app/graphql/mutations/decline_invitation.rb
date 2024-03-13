module Mutations
  class DeclineInvitation < BaseMutation
    description 'Declines an additional owner invitation'

    argument :id, ID, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    def resolve(id:)
      invitation = Invitation.find_by(id: id)
      unless invitation
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'That invitation could not be found')]
          )
        )
      end

      invitation.update(declined_at: Time.current, expired_at: Time.current)
      invitation
        .account
        .users
        .map do |user|
          ActivityEvent.create(
            user: user,
            event: Activity::AdditionalOwners::InviteeDeclined::EVENT,
            meta: {
              id: invitation.id,
              async: true
            }
          )
        end
      if current_user.person_applications.empty?
        eraser =
          ::Users::IdentityEraser.new(
            email: current_user.email,
            phone_number: current_user.phone_number,
            user: current_user
          )
        eraser.process
      end

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
