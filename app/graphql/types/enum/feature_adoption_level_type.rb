module Types
  module Enum
    class FeatureAdoptionLevelType < Base
      graphql_name 'FeatureAdoptionLevelType'
      description 'Represents the level of adoption a team has for Zeta features'

      value 'not_funded'
      value 'funded_1'
      value 'funded_2'
      value 'funded_3'
    end
  end
end
