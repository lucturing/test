module Types
  class CxComplaintFilterCountType < BaseObject
    description 'The counts resolved and unresolved complaints'

    field :title, String, null: true
    field :count, Integer, null: true
  end
end
