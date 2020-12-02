module Types
  class CohortType < BaseObject
    description 'A cohort'

    field :id, ID, null: true
    field :name, String, null: true
    field :features, [String], null: true
  end
end
