module Resolvers
  class PaycheckFrequencyMapping < BaseResolver
    type String, null: true

    def resolve
      return {}.to_json unless current_user
      PaydayFrequencyMapping.mapping.to_json
    end
  end
end
