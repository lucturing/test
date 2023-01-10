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
    external_id { SecureRandom.hex }
    name { Faker::Company.name }
    mcc { rand(1000..9999) }
    city { 'Happytown' }
    state { 'VA' }
    postal_code { '22963' }
    country { 'US' }
  end
end
