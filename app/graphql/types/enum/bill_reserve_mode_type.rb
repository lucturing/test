module Types
  module Enum
    class BillReserveModeType < Base
      graphql_name 'BillReserveModeType'
      description 'Types of supported bill reserve modes'

      (Bill.reserve_modes).map { |k, val| value val }
    end
  end
end
