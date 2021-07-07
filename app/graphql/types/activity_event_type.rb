module Types
  class ActivityEventType < BaseObject
    field :id, ID, null: true
    field :event, String, null: true
  end
end
