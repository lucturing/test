module Mutations
  class EditTeam < BaseMutation
    description 'Edit a team'

    argument :id, ID, required: true
    argument :name, String, required: false

    field :team, Types::TeamType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil)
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

      OpenStruct.new(team: team, errors: [])
    end
  end
end
