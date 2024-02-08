module Mutations
  class DeleteInvitation < BaseMutation
    description 'Archives an invitation'

    argument :id, String, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      invitation =
        Invitation.unclaimed.not_deleted.find_by(
          account: current_user.accounts,
          id: id
        )

      unless invitation
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if invitation.update(deleted_at: Time.current, deleter: current_user)
        return OpenStruct.new(ok: true, error: [])
      end
    end
  end
end
