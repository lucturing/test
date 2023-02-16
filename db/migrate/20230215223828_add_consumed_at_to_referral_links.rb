class AddConsumedAtToReferralLinks < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_links, :consumed_at, :datetime
    add_index :referral_links, [:consumed_at, :deactivated_at]
  end
end
