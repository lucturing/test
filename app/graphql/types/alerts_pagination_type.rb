module Types
  class AlertsPaginationType < BaseObject
    field :page, Integer, null: true
    field :per_page, Integer, null: true
    field :total, Integer, null: true
    field :alerts, [Types::AlertType], null: true
  end
end
