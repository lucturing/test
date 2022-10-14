module Resolvers
  class TeamFeatureAdoptionLevel < BaseResolver
    argument :id, ID, required: false

    type Types::Enum::FeatureAdoptionLevelType, null: true

    def resolve(id:)
      return nil unless current_user
      team = current_user.teams.find_by(id: id)

      ::Teams::FeatureAdoptionLevel.code(team&.feature_adoption_level)
    end
  end
end
