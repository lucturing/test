class RemoveDefaultValueFromGoals < ActiveRecord::Migration[6.0]
  def change
    change_column :goals,
                  :target_amount_in_cents,
                  :integer,
                  null: true, default: nil
  end
end
