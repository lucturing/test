module Types
  module Enum
    class PaycheckFrequencyType < Base
      graphql_name 'PaycheckFrequencyType'
      description 'Types of supported paycheck frequencies'

      value 'weekly'
      value 'every_other_week'
      value 'semi_monthly'
      value 'monthly'
    end
  end
end
