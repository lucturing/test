module Mutations
  class EditPushSettings < BaseMutation
    argument :push_new_charges, Boolean, required: false
    argument :push_balance_updates, Boolean, required: false
    argument :push_partner_alerts, Boolean, required: false
    argument :team_id, ID, required: false

    field :errors, [Types::ErrorType], null: true
    field :push_settings, Types::PushSettingsType, null: true

    def resolve(
      push_new_charges: nil,
      push_balance_updates: nil,
      push_partner_alerts: nil,
      team_id: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            errors: [error_response('user', 'must be signed in')],
            push_settings: {}
          )
        )
      end

      team_memberships =
        if team_id.nil?
          current_user
            .team_memberships
            .joins(:team)
            .merge(Team.active.with_open_accounts)
        else
          current_user.team_memberships.where(team_id: team_id)
        end

      if team_memberships.blank?
        return(
          OpenStruct.new(
            errors: [error_response('team_membership', 'could not be found')],
            push_settings: {}
          )
        )
      end

      update_params = {
        push_new_charges: push_new_charges,
        push_balance_updates: push_balance_updates,
        push_partner_alerts: push_partner_alerts
      }.compact

      if team_memberships.update_all(update_params)
        OpenStruct.new(
          errors: [],
          push_settings: {
            push_new_charges: team_memberships.first.push_new_charges,
            push_balance_updates: team_memberships.first.push_balance_updates,
            push_partner_alerts: team_memberships.first.push_partner_alerts
          }
        )
      else
        return(
          OpenStruct.new(
            errors: [error_response('team_membership', 'could not be updated')],
            push_settings: {}
          )
        )
      end
    end
  end
end
