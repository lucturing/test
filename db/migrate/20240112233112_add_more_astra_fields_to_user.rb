class AddMoreAstraFieldsToUser < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :astra_rejection_reasons, :text, array: true, default: [], null: false
    add_column :users, :astra_id, :string
    add_index :users, :astra_id, unique: true
  end
end
