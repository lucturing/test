class AddMilestoneFieldsToGoals < ActiveRecord::Migration[6.0]
  def change
    add_column :goals, :funded_quarter_at, :datetime
    add_column :goals, :funded_half_at, :datetime
    add_column :goals, :funded_three_quarters_at, :datetime
    add_column :goals, :funded_full_at, :datetime
  end
end
