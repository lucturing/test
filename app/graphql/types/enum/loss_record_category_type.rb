module Types
  module Enum
    class LossRecordCategoryType < Base
      graphql_name 'LossRecordCategoryType'
      description 'Types of loss supported by the system'

      LossRecord.categories.values.each { |val| value val }
    end
  end
end
