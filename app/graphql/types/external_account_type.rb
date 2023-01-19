module Types
  class ExternalAccountType < BaseObject
    description 'An external account record'

    field :id, ID, null: true
    field :account_type, String, null: true
    field :apr_percentage_x_100, Integer, null: true
    field :apr_type, String, null: true
    field :balance_in_cents, Integer, null: true
    field :balance_in_cents_subject_to_apr, Integer, null: true
    field :interest_charge_amount_in_cents, Integer, null: true
    field :is_overdue, Boolean, null: true
    field :last_data_update_at, GraphQL::Types::ISO8601Date, null: true
    field :last_payment_amount_in_cents, Integer, null: true
    field :last_payment_date, GraphQL::Types::ISO8601Date, null: true
    field :last_statement_balance_in_cents, Integer, null: true
    field :last_statement_issue_date, GraphQL::Types::ISO8601Date, null: true
    field :linked, Boolean, null: true
    field :can_be_relinked, Boolean, null: true
    field :mask, String, null: true
    field :minimum_payment_amount_in_cents, Integer, null: true
    field :name, String, null: true
    field :next_payment_due_date, GraphQL::Types::ISO8601Date, null: true
    field :creator, Types::UserType, null: true
    field :institution_name, String, null: true

    field :logo_base64, String, null: true
    field :brand_color, String, null: true
  end
end
