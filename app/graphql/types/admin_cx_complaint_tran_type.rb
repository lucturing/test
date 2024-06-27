module Types
  class AdminCxComplaintTranType < BaseObject
    description 'A link between a cx complaint record and a transaction'

    field :id, ID, null: true
    field :cx_complaint_id, ID, null: true
    field :tran_id, ID, null: true
    field :relation_type, String, null: true
    field :dispute_id, String, null: true

    field :tran, Types::TransactionType, null: true
  end
end
