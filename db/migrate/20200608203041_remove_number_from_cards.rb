class RemoveNumberFromCards < ActiveRecord::Migration[6.0]
  def change
    remove_column :cards, :number
  end
end
