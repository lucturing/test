# == Schema Information
#
# Table name: merchants
#
#  id          :bigint           not null, primary key
#  city        :string
#  country     :string
#  mcc         :string           not null
#  name        :string           not null
#  postal_code :string
#  state       :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  external_id :string           not null
#
# Indexes
#
#  index_merchants_on_external_id_and_mcc  (external_id,mcc) UNIQUE
#  index_merchants_on_mcc                  (mcc)
#
require 'rails_helper'

RSpec.describe Merchant, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
