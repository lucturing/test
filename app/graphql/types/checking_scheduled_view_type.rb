module Types
  class CheckingScheduledViewType < BaseObject
    description "Data objects needed for the checking screen's scheduled section"
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :transfers, [Types::TransferType], null: true
    field :check_deposits, [Types::CheckDepositType], null: true
  end
end
