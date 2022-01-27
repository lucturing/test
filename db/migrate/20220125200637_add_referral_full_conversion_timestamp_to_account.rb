class AddReferralFullConversionTimestampToAccount < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :qualified_for_referral_full_conversion_at, :datetime
  end
end
