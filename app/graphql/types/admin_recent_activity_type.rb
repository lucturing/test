module Types
  class AdminRecentActivityType < BaseObject
    field :id, ID, null: true
    field :zeta_context, String, null: true, method: :context
    field :message, String, null: true
  end
end
