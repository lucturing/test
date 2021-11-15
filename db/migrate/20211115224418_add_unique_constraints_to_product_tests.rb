class AddUniqueConstraintsToProductTests < ActiveRecord::Migration[6.1]
  def change
    add_index :product_tests, :name, unique: true
    remove_index :product_test_assignments, [:participant_type, :participant_id], name: 'index_product_test_assignments_on_participant'
    add_index :product_test_assignments, [:participant_type, :participant_id], unique: true, name: 'index_product_test_assignments_on_participant'
    add_column :product_tests, :scope, :string, null: false
  end
end
