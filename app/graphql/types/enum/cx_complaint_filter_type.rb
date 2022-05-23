module Types
  module Enum
    class CxComplaintFilterType < Base
      graphql_name 'CxComplaintFilterType'
      description "Options are #{CxComplaint::FILTERS.join(', ')}"

      CxComplaint::FILTERS.map { |val| value val }
    end
  end
end
