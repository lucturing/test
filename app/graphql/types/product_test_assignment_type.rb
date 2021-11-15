module Types
  class ProductTestAssignmentType < BaseObject
    description 'Information about a product test'

    field :name, String, null: true, description: 'Unique name of this test'
    def name
      object.product_test.name
    end
    field :variant,
          String,
          null: true,
          description: "Name of the test variant that's assigned"
  end
end
