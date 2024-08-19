module Types
  class AdminPaycheckStreamType < BaseObject
    description 'Paycheck Streams detected against an account'

    field :id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :name, String, null: true
    field :suggested_automation_name, String, null: true
    field :company_name, String, null: true
    field :company_external_id, String, null: true
    field :company_desc, String, null: true
    field :average_amount_in_cents, Integer, null: true
    field :latest_amount_in_cents, Integer, null: true
    field :automatable, Boolean, null: true, method: :automatable?

    field :frequency, String, null: true
    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :first_occurrence_at, GraphQL::Types::ISO8601Date, null: true
    field :last_occurrence_at, GraphQL::Types::ISO8601Date, null: true
    field :next_occurrence_at, GraphQL::Types::ISO8601Date, null: true

    field :owner, Types::AdminUserType, null: true
    field :incoming_ach_data, [Types::AdminIncomingAchDatumType], null: true
    def incoming_ach_data
      object.incoming_ach_data.order(effective_date: :desc)
    end
    field :automations, [Types::AdminAutomationType], null: true
    def automations
      object.automations.order(created_at: :desc)
    end
    field :possible_trans, [Types::TransactionType], null: true
    def possible_trans
      object.possible_trans
      .not_expired
      .order(:display_date)
    end
  end
end
