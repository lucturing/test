class AddDefaultBooleanToCardProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :card_products, :default, :boolean, null: false, default: false
    add_index :card_products, [:default, :modality, :bank_client]
    change_column :card_products, :bank_client, :string, null: false, default: 'fbo'
  end
end
