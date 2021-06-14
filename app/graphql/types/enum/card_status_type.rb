module Types
  module Enum
    class CardStatusType < Base
      description 'Statuses of a card object'

      Card::STATUS_CODES.map { |val| value val }
    end
  end
end
