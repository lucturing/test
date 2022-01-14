module Subscriptions
  class TeamFeatureAdoptionLevel < BaseSubscription
    argument :id, ID, required: true
    field :feature_adoption_level,
          Types::Enum::FeatureAdoptionLevelType,
          null: true

    def subscribe(id:)
      return nil unless current_user

      team = current_user.teams.find_by(id: id)
      OpenStruct.new(
        feature_adoption_level:
          Teams::FeatureAdoptionLevel.code(team&.feature_adoption_level)
      )
    end

    def update(id:)
      return nil unless current_user

      team = current_user.teams.find_by(id: id)
      OpenStruct.new(
        feature_adoption_level:
          Teams::FeatureAdoptionLevel.code(team&.feature_adoption_level)
      )
    end
  end
end
