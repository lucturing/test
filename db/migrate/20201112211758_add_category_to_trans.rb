class AddCategoryToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :category_id, :integer
    add_index :trans, :category_id
    remove_column :trans, :category
  end
end
