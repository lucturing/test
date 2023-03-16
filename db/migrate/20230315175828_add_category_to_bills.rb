class AddCategoryToBills < ActiveRecord::Migration[6.1]
  def change
    add_column :bills, :category, :string
  end
end
