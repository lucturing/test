# == Schema Information
#
# Table name: partner_offer_analytics
#
#  id               :bigint           not null, primary key
#  data             :jsonb            not null
#  duuid            :string
#  ip_address       :string
#  name             :string           not null
#  processed_at     :datetime
#  source           :string
#  target           :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  partner_offer_id :integer
#  user_id          :integer          not null
#
# Indexes
#
#  index_partner_offer_analytics_on_name              (name)
#  index_partner_offer_analytics_on_partner_offer_id  (partner_offer_id)
#  index_partner_offer_analytics_on_user_id           (user_id)
#
FactoryBot.define do
  factory :partner_offer_analytic do
    user_id { 1 }
    duuid { "MyString" }
    ip_address { "MyString" }
    name { "MyString" }
    source { "MyString" }
    target { "MyString" }
    data { "" }
    processed_at { "2022-04-18 12:17:08" }
  end
end
