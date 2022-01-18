class CreateReferralLinks < ActiveRecord::Migration[6.1]
  def change
    create_table :referral_links do |t|
      t.integer :referral_offer_id, null: false
      t.integer :owner_id, null: false
      t.string :owner_type, null: false
      t.string :slug, null: false
      t.datetime :deactivated_at
      t.datetime :flagged_at
      t.string :flag_level

      t.timestamps
    end
    add_index :referral_links, :referral_offer_id
    add_index :referral_links, [:owner_id, :owner_type]
    add_index :referral_links, [:owner_id, :owner_type, :deactivated_at], name: 'by_deactivated_for_owner_idx'
    add_index :referral_links, :slug, unique: true
    
  end
end
