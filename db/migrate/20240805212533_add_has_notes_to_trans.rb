class AddHasNotesToTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :has_notes, :boolean, null: false, default: false

    add_index :trans, :has_notes
  end
end
