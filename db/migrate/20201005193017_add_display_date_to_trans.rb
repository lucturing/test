class AddDisplayDateToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :display_date, :date
    add_index :trans, :display_date
  end
end
