class MigrateUsersToCohortId < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :cohort_id, :integer
    add_index :users, :cohort_id
  end
end
