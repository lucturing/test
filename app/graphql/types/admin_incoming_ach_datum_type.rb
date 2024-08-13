module Types
  class AdminIncomingAchDatumType < BaseObject
    description 'Incoming ACH datum for an account'

    field :id, ID, null: true
    field :account_type, String, null: true
    field :amount_in_cents, Integer, null: true
    field :company_desc, String, null: true
    field :company_external_id, String, null: true
    field :company_name, String, null: true
    field :confidence_scores, GraphQL::Types::JSON, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :description, String, null: true
    field :direction, String, null: true
    field :effective_date, GraphQL::Types::ISO8601Date, null: true
    field :external_id, String, null: true
    field :nacha_body, GraphQL::Types::JSON, null: true
    field :name, String, null: true
    field :original_transaction_id, String, null: true
    field :paycheck_stream_id, ID, null: true
    field :related_transaction_ids, [ID], null: true
    field :risk_score, Integer, null: true
    field :sec_code, String, null: true
    field :status, String, null: true
    field :trace_number, String, null: true
    field :transaction_code, String, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true

    field :account, Types::AdminAccountType, null: true
    field :paycheck_stream, Types::AdminPaycheckStreamType, null: true
    field :tran, Types::AdminTransactionType, null: true
  end
end
