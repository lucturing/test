module Types
  class AdminDisbursementResultType < Types::BaseObject
    description 'A disbursement and its recommendations for a given automation instance and trigger amount'

    field :id, ID, null: true
    def id
      SecureRandom.uuid
    end

    field :disbursement, Types::DisbursementEffectType, null: true
    field :requested_amount, Integer, null: true
    field :recommended_amount, Integer, null: true
  end
end
