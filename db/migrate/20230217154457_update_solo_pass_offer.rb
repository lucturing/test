class UpdateSoloPassOffer < ActiveRecord::Migration[6.1]
  def change
    ReferralOffer.find_by(code: 'solo_pass')&.update(max_conversion_count: 1)  
  end
end
