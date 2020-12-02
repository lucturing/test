class RemoveCohortFromUsers < ActiveRecord::Migration[6.0]
  def change
    remove_column :users, :cohort
  end
end
