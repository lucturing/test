class AddSpendFromEditorIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :spend_from_editor_id, :integer
  end
end
