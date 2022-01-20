class CreateReferralOffers < ActiveRecord::Migration[6.1]
  def change
    create_table :referral_offers do |t|
      t.string :name, null: false
      t.integer :referrer_payout_in_cents, null: false, default: 0
      t.integer :referred_payout_in_cents, null: false, default: 0
      t.integer :max_referrer_payout_in_cents, null: false, default: 0
      t.string :conversion_trigger, null: false, default: 'account_approved'
      t.string :payout_trigger, null: false, default: 'first_direct_deposit'
      t.integer :day_limit_from_impression_to_conversion_trigger, null: false, default: 30
      t.integer :day_limit_from_conversion_to_payout, null: false, default: 60
      t.string :fraud_risk, null: false, default: 'user'

      t.timestamps
    end
  end
end
