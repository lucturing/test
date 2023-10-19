class AddPositionToCards < ActiveRecord::Migration[7.0]
  def change
    add_column :cards, :position, :integer
    add_index :cards, [:position, :user_id, :account_id], unique: true
  end
end
