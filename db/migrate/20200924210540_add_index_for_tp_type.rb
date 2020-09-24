class AddIndexForTpType < ActiveRecord::Migration[6.0]
  def up
    change_column :trans, :tp_type, :string, default: 'purchase'
    Tran.where(tp_type: nil).update_all(tp_type: 'purchase')
    add_index :trans, :tp_type
  end

  def down
    change_column :trans, :tp_type, :string, default: nil
    remove_index :trans, :tp_type
  end
end
