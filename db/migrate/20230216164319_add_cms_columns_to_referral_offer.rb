class AddCmsColumnsToReferralOffer < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_offers, :max_conversion_count, :integer
    add_column :referral_offers, :card_title, :string
    add_column :referral_offers, :card_image_url, :string
    add_column :referral_offers, :card_description_template, :string
    add_column :referral_offers, :card_cta_copy, :string
    add_column :referral_offers, :card_text_color, :string
    add_column :referral_offers, :card_background_color, :string
    add_column :referral_offers, :code, :string, null: false, default: 'unset'
  end
end
