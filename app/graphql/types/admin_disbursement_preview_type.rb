module Types
  class AdminDisbursementPreviewType < Types::BaseObject
    description 'A preview of how disbursements would be made for a given automation instance and trigger amount'

    field :id, ID, null: true
    def id
      SecureRandom.uuid
    end
    field :available_to_spend_amount, Integer, null: true
    field :remaining_amount, Integer, null: true
    field :fallback_amount, Integer, null: true
    field :results, [Types::AdminDisbursementResultType], null: true
  end
end
