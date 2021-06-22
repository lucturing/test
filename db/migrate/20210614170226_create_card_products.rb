class CreateCardProducts < ActiveRecord::Migration[6.1]
  def change
    create_table :card_products do |t|
      t.string :card_front_image_file_id
      t.string :card_back_image_file_id
      t.string :status, null: false
      t.string :modality, null: false, default: 'physical'
      t.string :external_id, null: false
      t.string :bank_client, null: false, default: 'miser'

      t.timestamps
    end

    add_index :card_products, :status
    add_index :card_products, :external_id, unique: true
  end
end
