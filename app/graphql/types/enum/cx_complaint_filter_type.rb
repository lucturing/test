module Types
  module Enum
    class CxComplaintFilterType < Base
      graphql_name 'CxComplaintFilterType'
      description 'resolved, unresolved and all'

      CxComplaint::FILTERS.map { |val| value val }
    end
  end
end
