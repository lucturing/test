class AddCohortToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :cohort, :string
    add_index :users, :cohort
  end
end
