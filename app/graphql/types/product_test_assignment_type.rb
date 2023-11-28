module Types
  class ProductTestAssignmentType < BaseObject
    description 'Information about an assigned product test'

    field :name, String, null: true, description: 'Unique name of this test'
    field :variant,
          String,
          null: true,
          description: "Name of the test variant that's assigned"
    field :scope,
          String,
          null: true,
          description: 'The scope of the assigned test (user, account, etc.)'
    field :participant_type, String, null: true
    field :participant_id, ID, null: true
  end
end
