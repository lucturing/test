module Featureable
  extend ActiveSupport::Concern

  included do
    has_many :feature_accesses, as: :owner
    has_many :features, through: :feature_accesses
    has_many :enabled_feature_accesses,
             -> { enabled },
             class_name: FeatureAccess.name,
             as: :owner
    has_many :enabled_features,
             through: :enabled_feature_accesses,
             source: :feature

    def feature_enabled?(feature_name)
      enabled_features.exists?(name: feature_name)
    end

    def enable_feature(feature_name)
      feature =
        ::Feature.find_by(type: "#{self.class.name}Feature", name: feature_name)
      return false unless feature.present?

      Features::Flipper.new(owner: self, feature: feature).enable
    end
  end
end
