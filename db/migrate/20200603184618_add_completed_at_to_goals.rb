class AddCompletedAtToGoals < ActiveRecord::Migration[6.0]
  def change
    add_column :goals, :completed_at, :datetime
    add_index :goals, :completed_at
  end
end
