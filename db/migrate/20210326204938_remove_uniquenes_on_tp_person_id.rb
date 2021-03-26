class RemoveUniquenesOnTpPersonId < ActiveRecord::Migration[6.0]
  def change
    remove_index :users, :tp_person_id
    add_index :users, :tp_person_id
  end
end
