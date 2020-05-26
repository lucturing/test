class ChangeRequiredOnGoalFields < ActiveRecord::Migration[6.0]
  def change
    change_column :goals, :target_date, :date, null: true
    change_column :goals, :target_amount_in_cents, :integer, default: nil, required: false
  end
end
