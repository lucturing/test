class AddMaxConversionCountToReferralLinks < ActiveRecord::Migration[7.0]
  def change
    add_column :referral_links, :max_conversion_count, :integer
  end
end
