module Types
  class AdminCxComplaintType < BaseObject
    description 'A cx complaint record'

    field :conversation_id, ID, null: true
    field :complaint_origin, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :creator_id, ID, null: true
    field :creator_type, String, null: true
    field :cx_lead, String, null: true
    field :date_of_complaint, GraphQL::Types::ISO8601Date, null: true
    field :date_of_resolution, GraphQL::Types::ISO8601Date, null: true
    field :description, String, null: true
    field :escalate_to_piermont, Boolean, null: true
    field :escalated_to_piermont_at, GraphQL::Types::ISO8601DateTime, null: true
    field :id, ID, null: true
    field :raised_to_compliance, Boolean, null: true
    field :received_by, String, null: true
    field :reported_by, String, null: true
    field :reported_to_regulatory_authority, Boolean, null: true
    field :requester, Types::AdminUserType, null: true
    field :resolution, String, null: true
    field :status, String, null: true
    field :sub_tag, String, null: true
    field :tag, String, null: true
    # DEPRECATED
    field :transactions, [Types::TransactionType], null: true, method: :trans
    field :undisputed_transactions,
          [Types::TransactionType],
          null: true,
          method: :undisputed_trans
    field :paid_out_by_zeta_transactions,
          [Types::TransactionType],
          null: true,
          method: :paid_out_by_zeta_trans
    # NEW
    field :disputed_cx_complaint_trans, [Types::AdminCxComplaintTranType], null: true
    field :undisputed_cx_complaint_trans, [Types::AdminCxComplaintTranType], null: true
    field :paid_out_by_zeta_cx_complaint_trans, [Types::AdminCxComplaintTranType], null: true

    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :user_ids, [ID], null: true
  end
end
