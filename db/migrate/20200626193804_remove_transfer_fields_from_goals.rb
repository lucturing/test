class RemoveTransferFieldsFromGoals < ActiveRecord::Migration[6.0]
  def change
    remove_column :goals, :auto_amount_in_cents
    remove_column :goals, :auto_day_one
    remove_column :goals, :auto_day_two
    remove_column :goals, :auto_month_one
    remove_column :goals, :auto_month_two
    remove_column :goals, :auto_frequency
    remove_column :goals, :auto_source_type
    remove_column :goals, :auto_source_id
    remove_column :goals, :auto_start_date
    remove_column :goals, :autosave
  end
end
