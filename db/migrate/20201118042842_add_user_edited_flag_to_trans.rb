class AddUserEditedFlagToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :category_editor_id, :integer
  end
end
