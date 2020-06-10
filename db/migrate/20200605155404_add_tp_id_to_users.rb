class AddTpIdToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :tp_id, :string
    add_index :users, :tp_id
  end
end
