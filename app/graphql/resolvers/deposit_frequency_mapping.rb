module Resolvers
  class DepositFrequencyMapping < BaseResolver
    type String, null: true

    def resolve
      return {}.to_json unless current_user
      ::DepositFrequencyMapping.mapping.to_json
    end
  end
end
