module FeatureAdoptionLevelable
  extend ActiveSupport::Concern

  included do
    after_save :update_feature_adoption_level,
               if: :update_feature_adoption_level?

    def update_feature_adoption_level?
      raise(
        NotImplementedError,
        "#update_feature_adoption_level? is not implemented for #{self.class} (see FeatureAdoptionLevelable)"
      )
    end

    def update_feature_adoption_level
      unless defined?(team)
        raise(
          NotImplementedError,
          "#team is not implemented for #{self.class} (see FeatureAdoptionLevelable)"
        )
      end

      ::Teams::FeatureAdoptionLevel.update(team: team) if team.present?
    end
  end
end
