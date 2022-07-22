module Resolvers
  class Recommendations < BaseResolver
    type [Types::RecommendationType], null: true

    def resolve
      return nil unless current_user

      ::Recommendation.all
    end
  end
end
