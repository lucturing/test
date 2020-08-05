class AddTpPersonIdToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :tp_person_id, :string
    add_index :users, :tp_person_id, unique: true
  end
end
