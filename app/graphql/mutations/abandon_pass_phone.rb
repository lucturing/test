module Mutations
  class AbandonPassPhone < BaseMutation
    description "Warning - Destructive. This destroys the current user's partner, invitation, and relationship to reset state from pass the phone"

    argument :platform, String, required: false

    field :ok,
          Boolean,
          null: true,
          description: 'Whether it completed successfully'
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors from reverting'

    def resolve(platform: 'mobile')
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      abandoner = Invitations::PassPhoneAbandoner.new(user: current_user)
      abandoner.process
      if abandoner.errors.present?
        OpenStruct.new(ok: false, errors: [])
      else
        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
