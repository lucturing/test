class CreateProductTestAssignments < ActiveRecord::Migration[6.1]
  def change
    create_table :product_test_assignments do |t|
      t.references :participant, polymorphic: true, null: false
      t.references :product_test, null: false
      t.string :variant, null: false

      t.timestamps
    end
  end
end
