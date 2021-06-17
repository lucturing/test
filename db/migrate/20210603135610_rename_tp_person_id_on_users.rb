class RenameTpPersonIdOnUsers < ActiveRecord::Migration[6.1]
  def change
    rename_column :users, :tp_person_id, :archived_tp_person_id
  end
end
