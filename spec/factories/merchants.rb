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
FactoryBot.define do
  factory :merchant do
    external_id { "MyString" }
    name { "MyString" }
    mcc { "MyString" }
    city { "MyString" }
    state { "MyString" }
    postal_code { "MyString" }
    country { "MyString" }
  end
end
