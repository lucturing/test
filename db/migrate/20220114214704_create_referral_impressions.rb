class CreateReferralImpressions < ActiveRecord::Migration[6.1]
  def change
    create_table :referral_impressions do |t|
      t.string :token, null: false
      t.string :ip_address
      t.string :os
      t.integer :referral_link_id, null: false
      t.integer :referred_user_id
      t.integer :referred_account_id
      t.datetime :converted_at
      t.datetime :full_conversion_at
      t.datetime :invalidated_at
      t.string :invalidated_reason
      t.datetime :expired_at
      t.string :expired_reason
      t.date :process_on
      t.datetime :processed_at
      t.datetime :flagged_at
      t.string :flag_level
      t.datetime :previously_flagged_at

      t.timestamps
    end

    add_index :referral_impressions, :token
    add_index :referral_impressions, [:token, :ip_address, :os]
    add_index :referral_impressions, [:token, :expired_at]
    add_index :referral_impressions, :referral_link_id
    add_index :referral_impressions, :referred_user_id
    add_index :referral_impressions, :invalidated_at
    add_index :referral_impressions, [:process_on, :processed_at]
    add_index :referral_impressions, :flagged_at
  end
end
