class ChangeDisplayDateOnPossibleTrans < ActiveRecord::Migration[6.0]
  def change
    remove_column :possible_trans, :display_date
    add_column :possible_trans, :display_date, :date, null: false
    add_index :possible_trans, :display_date
  end
end
