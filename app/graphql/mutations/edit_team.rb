module Mutations
  class EditTeam < BaseMutation
    description 'Edit a team'

    argument :id, ID, required: true
    argument :name, String, required: false
    argument :balance_preference, String, required: false

    field :team, Types::TeamType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil, balance_preference: nil)
      unless current_user
        return(
          OpenStruct.new(
            team: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      team = current_user.teams.active.find_by(id: id)

      unless team
        return(
          OpenStruct.new(
            team: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      team.update(name: name) if name.present?
      if balance_preference.present?
        team
          .team_memberships
          .find_by(user: current_user)
          .update(balance_preference: balance_preference)
      end

      OpenStruct.new(team: team, errors: [])
    end
  end
end
