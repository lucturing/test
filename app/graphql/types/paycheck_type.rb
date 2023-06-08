module Types
  class PaycheckType < BaseObject
    description 'Paycheck that has automations associated with it'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :activated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :active, Boolean, null: true, method: :active?
    field :amount_in_cents, Integer, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :creator_id, ID, null: true
    field :creator_name, String, null: true
    def creator_name
      object.creator&.name
    end
    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :deleter_id, ID, null: true
    field :deleter_type, String, null: true
    field :derived_schedule_dates, [GraphQL::Types::ISO8601Date], null: true
    field :frequency, String, null: true
    field :name, String, null: true
    field :next_predicted_date, GraphQL::Types::ISO8601Date, null: true
    field :starts_on, GraphQL::Types::ISO8601Date, null: true
    field :owner_id, ID, null: true
    field :owner_name, String, null: true
    def owner_name
      object.owner&.name
    end
    field :paycheck_rules, [Types::PaycheckRuleType], null: true
    field :payday_instances, [Types::PaydayInstanceType], null: true
    field :recurring_item_stream_id, ID, null: true
  end
end
