class ChangeCardObjectForTp < ActiveRecord::Migration[6.0]
  def change
    add_column :cards, :last_four, :integer, null: false
    remove_column :cards, :pin_fail_count
    remove_column :cards, :pin_fail_date
    remove_column :cards, :security_code
    remove_column :cards, :galileo_id
    add_column :cards, :tp_id, :string, null: false
    add_index :cards, :tp_id, unique: true
    remove_column :cards, :freeze_info
    remove_column :cards, :expiry_date
  end
end
