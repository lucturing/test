class AddCompanionIdToCards < ActiveRecord::Migration[7.0]
  def change
    add_column :cards, :companion_id, :integer
    add_index :cards, :companion_id
  end
end
