module Types
  class AdminDisbursementPreviewType < Types::BaseObject
    description 'A preview of how disbursements would be made for a given automation instance and trigger amount'

    field :id, ID, null: true
    def id
      SecureRandom.uuid
    end
    field :remaining_amount, Integer, null: true
    field :results, [Types::AdminDisbursementResultType], null: true
  end
end
