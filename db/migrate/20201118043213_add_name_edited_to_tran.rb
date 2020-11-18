class AddNameEditedToTran < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :name_editor_id, :integer
  end
end
