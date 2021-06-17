module Mutations
  class AbandonPassPhone < BaseMutation
    description "Warning - Destructive. This destroys the current user's partner, invitation, and relationship to reset state from pass the phone"

    argument :platform, String, required: false

    field :ok,
          Boolean,
          null: true, description: 'Whether it completed successfully'
    field :errors,
          [Types::ErrorType],
          null: true, description: 'Any errors from reverting'

    def resolve(platform: 'mobile')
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

      if partner.last_person_application_external_id
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'cannot do this')]
          )
        )
      end
      current_user.update(
        pending_partner_first_name: partner.first_name,
        pending_partner_last_name: partner.last_name,
        pending_partner_date_of_birth: partner.profile&.date_of_birth,
        pending_relationship_status: current_user.relationships.last.status
      )
      pfm_user = partner.pfm_user

      notif_msg =
        "[Joint Cards - #{ENV['SERVER_ENV']} - #{
          platform
        } Pass Device - Partner]\n"
      notif_msg +=
        "#{partner.first_name} (#{partner.email}) abandoned pass phone from #{
          current_user.first_name
        } (#{current_user.email})\n"
      notif_msg += "Source: none\n"
      notif_msg += 'Notes: none'

      SlackNotifier.send(notif_msg, user_activity: true)

      partner.profile.destroy
      partner.destroy

      # if this was a wasabi only identity, destroy it
      pfm_user.destroy if !pfm_user.env_initialized_on && !pfm_user.claimed_on

      current_user.relationships.last.destroy
      current_user.invitations.last.unclaim!

      AppMetric.today.reset_metric(:new_user_count)
      AppMetric.today.reset_metric(:new_relationship_count)

      return OpenStruct.new(ok: true, errors: [])
    end
  end
end
