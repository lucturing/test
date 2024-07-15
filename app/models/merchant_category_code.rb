# == Schema Information
#
# Table name: merchant_category_codes
#
#  id                       :bigint           not null, primary key
#  code                     :string           not null
#  companion_default_active :boolean          default(TRUE), not null
#  name                     :string           not null
#  physical_default_active  :boolean          default(TRUE), not null
#  virtual_default_active   :boolean          default(TRUE), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  index_merchant_category_codes_on_code                      (code) UNIQUE
#  index_merchant_category_codes_on_companion_default_active  (companion_default_active)
#
class MerchantCategoryCode < ApplicationRecord
  DEFAULT_GAS_STATION_CODE = '5542'
  scope :companion_disabled, -> { where(companion_default_active: false) }

  class << self
    def gas_stations
      where(code: DEFAULT_GAS_STATION_CODE)
    end
  end
end
