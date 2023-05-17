module Mutations
  class JoinWaitlist < BaseMutation
    description 'Adds a user to a waitlist'

    argument :list, Types::Enum::Waitlist, required: true
    argument :metadata, GraphQL::Types::JSON, required: false
    argument :team_id, ID, required: false

    field :user, Types::UserType, null: true
    field :team, Types::TeamType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(list:, team_id: nil, metadata: {})
      unless current_user
        return(
          OpenStruct.new(
            user: nil,
            team: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      member = team_id ? current_user.teams.find_by(id: team_id) : current_user
      if member.nil?
        return(
          OpenStruct.new(
            user: nil,
            team: nil,
            errors: [error_response('team', 'does not exist')]
          )
        )
      end

      if member.waitlists.pluck(:name).include?(list.to_s.downcase)
        return OpenStruct.new(user: current_user, team: nil, errors: [])
      end

      waitlist = Waitlist.find_by(name: list)

      unless waitlist
        return(
          OpenStruct.new(
            user: nil,
            team: nil,
            errors: [error_response('list', 'does not exist')]
          )
        )
      end

      signup =
        waitlist.waitlist_signups.create(
          member: member,
          metadata: metadata,
          creator: current_user
        )
      if signup.persisted?
        OpenStruct.new(
          user: current_user,
          team: team_id ? member : nil,
          errors: []
        )
      else
        OpenStruct.new(
          user: current_user,
          team: team_id ? member : nil,
          errors: model_errors(signup)
        )
      end
    end
  end
end
