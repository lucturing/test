module Types
  module Enum
    class BankFeaturesType < Base
      graphql_name 'BankFeaturesType'
      description 'Features of an account that can be toggled on and off'

      ::Bank::FEATURES.map { |val| value val }
    end
  end
end
