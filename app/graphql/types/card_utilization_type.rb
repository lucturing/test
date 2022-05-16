module Types
  class CardUtilizationType < BaseObject
    description "A card's utilization"

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :limit_amount_in_cents,
          Int,
          null: true,
          description: "The card's 24hour rolling window limit"
    field :velocity,
          Int,
          null: true,
          description: 'How much the card has spent in the last 24hrs'
    field :perc_utilized,
          Int,
          null: true,
          description:
            'The % of the limit the card has utilized today. 45 represents 45%'
    def perc_utilized
      return 0 unless @object.utilization
      (@object.utilization * 100).to_i
    end
    field :remaining_velocity,
          Int,
          null: true,
          description: 'How much is left the card can spend'
    field :actual_limit_amount_in_cents,
          Int,
          null: true,
          description: 'the underlying, unmutated limit amount'
  end
end
