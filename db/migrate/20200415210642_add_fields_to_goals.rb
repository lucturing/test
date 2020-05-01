class AddFieldsToGoals < ActiveRecord::Migration[6.0]
  def change
    add_column :goals, :auto_month_one, :integer
    add_column :goals, :auto_month_two, :integer
  end
end
