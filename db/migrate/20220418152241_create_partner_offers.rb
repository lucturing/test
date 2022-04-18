class CreatePartnerOffers < ActiveRecord::Migration[6.1]
  def change
    create_table :partner_offers do |t|
      t.string :title, null: false
      t.string :description, null: false
      t.string :image_url
      t.text :body, null: false
      t.string :cta_url
      t.string :cta_copy
      t.boolean :active, null: false, default: true
      t.integer :position

      t.timestamps
    end
    add_index :partner_offers, [:active, :position]
  end
end
