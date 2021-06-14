class RenameTpIdToArchiveOnUsers < ActiveRecord::Migration[6.1]
  def change
    rename_column :users, :tp_id, :archived_tp_id
  end
end
