class AddGalIdToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :gal_id, :string, null: false
    add_index :trans, :gal_id, unique: true
  end
end
