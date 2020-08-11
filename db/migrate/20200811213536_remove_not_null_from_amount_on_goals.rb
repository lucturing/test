class RemoveNotNullFromAmountOnGoals < ActiveRecord::Migration[6.0]
  def change
    change_column :goals, :target_amount_in_cents, :integer, null: true
  end
end
