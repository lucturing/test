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
require 'rails_helper'

RSpec.describe MerchantCategoryCode, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
