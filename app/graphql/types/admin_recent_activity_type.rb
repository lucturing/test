module Types
  class AdminRecentActivityType < BaseObject
    field :id, ID, null: true
    field :context, String, null: true
    field :message, String, null: true
  end
end
