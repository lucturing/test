class AddModalityToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :modality, :string, null: false, default: 'physical'
    add_index :cards, :modality
  end
end
