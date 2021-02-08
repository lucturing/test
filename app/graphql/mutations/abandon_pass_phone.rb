module Mutations
  class AbandonPassPhone < BaseMutation
    description "Warning - Destructive. This destroys the current user's partner, invitation, and relationship to reset state from pass the phone"

    field :ok,
          Boolean,
          null: true, description: 'Whether it completed successfully'
    field :errors,
          [Types::ErrorType],
          null: true, description: 'Any errors from reverting'

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      partner = current_user.partner

      unless partner
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must have a partner')]
          )
        )
      end

      if partner.tp_id
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'cannot do this')]
          )
        )
      end
      current_user.update(
        pending_partner_first_name: partner.first_name,
        pending_partner_last_name: partner.last_name,
        pending_partner_date_of_birth: partner.profile.date_of_birth,
        pending_relationship_status: current_user.relationships.last.status
      )
      pfm_user = partner.pfm_user
      SlackNotifier.send(
        "[ZJC] Pass Device Abandoned: #{partner.email}",
        user_activity: true
      )
      partner.profile.destroy
      partner.destroy

      # if this was a wasabi only identity, destroy it
      pfm_user.destroy if !pfm_user.env_initialized_on && !pfm_user.claimed_on

      current_user.relationships.last.destroy
      current_user.invitations.last.unclaim!

      return OpenStruct.new(ok: true, errors: [])
    end
  end
end
