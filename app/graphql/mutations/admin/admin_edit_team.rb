module Mutations
  module Admin
    class AdminEditTeam < BaseMutation
      description 'Edit a team Admin Edition'

      argument :id, ID, required: true
      argument :name, String, required: false
      argument :reason_for_edit, String, required: false

      field :team, Types::AdminTeamType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, name: nil, reason_for_edit: nil)
        unless current_admin
          return(
            OpenStruct.new(
              team: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        team = ::Team.find_by(id: id)

        unless team
          return(
            OpenStruct.new(
              team: nil,
              errors: [error_response('team', 'could not be found')]
            )
          )
        end

        team.update(name: name) if name.present?

        AdminLog.create(
          action: 'Mutations::Admin::EditTeam',
          params: {
            id: id,
            name: name,
            reason_for_edit: reason_for_edit
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          note: reason_for_edit
        )

        OpenStruct.new(team: team, errors: [])
      end
    end
  end
end
