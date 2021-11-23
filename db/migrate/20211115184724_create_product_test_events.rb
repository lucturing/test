class CreateProductTestEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :product_test_events do |t|
      t.references :product_test, null: false
      t.references :product_test_assignment
      t.string :variant, null: false
      t.string :event, null: false
      t.jsonb :data, default: {}

      t.timestamps
    end
  end
end