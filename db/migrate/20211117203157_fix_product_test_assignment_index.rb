class FixProductTestAssignmentIndex < ActiveRecord::Migration[6.1]
  def change
    remove_index :product_test_assignments, [:participant_type, :participant_id], unique: true, name: 'index_product_test_assignments_on_participant'
    add_index :product_test_assignments, [:participant_type, :participant_id], name: 'index_product_test_assignments_on_participant'
    add_index :product_test_assignments, [:product_test_id, :participant_type, :participant_id], unique: true, name: 'index_product_test_assignments_on_participant_and_test'
  end
end
