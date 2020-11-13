class AddFrequentlyUsedToCategories < ActiveRecord::Migration[6.0]
  def change
    add_column :categories, :frequently_used, :boolean, default: false
    add_index :categories, %i[relationship_id frequently_used]
  end
end
