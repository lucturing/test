module Mutations
  module Admin
    class EditEnabledTeamFeature < BaseMutation
      description 'Toggle on and off team features'

      argument :team_id,
               ID,
               required: true,
               description: 'The team ID to update'
      argument :feature,
               String,
               required: true,
               description: 'The team-level feature to toggle on or off'
      argument :enabled,
               Boolean,
               required: false,
               description: 'Value the feature should be toggled to'

      field :team,
            Types::AdminTeamType,
            null: true,
            description: 'The team being updated'
      field :errors,
            [Types::ErrorType],
            null: true,
            description:
              'Any errors from attemptying to modify enabled team features'

      def resolve(team_id:, feature:, enabled: true)
        unless current_admin
          return(
            OpenStruct.new(
              team: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        team = Team.find_by(id: team_id)

        unless team.present?
          return(
            OpenStruct.new(
              team: nil,
              errors: [error_response('team', 'could not be found')]
            )
          )
        end

        team_feature = ::TeamFeature.find_by(name: feature)

        unless feature.present? && team_feature.present?
          return(
            OpenStruct.new(
              team: nil,
              errors: [
                error_response('feature', 'no valid feature was passed in')
              ]
            )
          )
        end

        if team_feature.name == TeamFeature::PAYCHECK_AUTOMATION && enabled
          Subscriptions::Creator.new(
            household: team.household,
            subscription_plan: SubscriptionPlan.default_plan,
            billing_account: team.accounts.open.first
          ).process
        else
          flipper = Features::Flipper.new(owner: team, feature: team_feature)
          enabled ? flipper.enable : flipper.disable
        end

        OpenStruct.new(team: team.reload, errors: [])
      end
    end
  end
end
