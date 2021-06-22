module Types
  module Enum
    class CardTerminationReasonType < Base
      description 'Statuses of a card object'

      Card::TERMINATION_REASONS.map { |val| value val }
    end
  end
end
