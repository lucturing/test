class CreatePartnerOfferAnalytics < ActiveRecord::Migration[6.1]
  def change
    create_table :partner_offer_analytics do |t|
      t.integer :user_id, null: false
      t.integer :partner_offer_id
      t.string :duuid
      t.string :ip_address
      t.string :name, null: false
      t.string :source
      t.string :target
      t.jsonb :data, null: false, default: {}
      t.datetime :processed_at

      t.timestamps
    end

    add_index :partner_offer_analytics, :user_id
    add_index :partner_offer_analytics, :name
    add_index :partner_offer_analytics, :partner_offer_id
  end
end
