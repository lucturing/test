module Types
  class CounterpartyBalancesType < BaseObject
    description 'The balance segments of an counterparty'

    field :current_balance, Integer, null: true
    field :available_balance, Integer, null: true
    field :last_updated_at, String, null: true
    def last_updated_at
      @object.last_updated_at&.iso8601
    end
  end
end
