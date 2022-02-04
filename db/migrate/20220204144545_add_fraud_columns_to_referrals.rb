class AddFraudColumnsToReferrals < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_links, :snooze_until, :datetime
    add_column :referral_links, :last_snoozed_at, :datetime
    add_column :referral_links, :previously_flagged_at, :datetime
    add_column :referral_links, :admin_note, :datetime
  end
end
