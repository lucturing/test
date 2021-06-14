class MakeAccountIdOnGoalsRequired < ActiveRecord::Migration[6.1]
  def change
    change_column :goals, :account_id, :integer, null: false
  end
end
