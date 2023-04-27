# == Schema Information
#
# Table name: plaid_institutions
#
#  id            :bigint           not null, primary key
#  logo_base64   :text
#  name          :string
#  primary_color :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  external_id   :string
#
# Indexes
#
#  index_plaid_institutions_on_external_id  (external_id) UNIQUE
#
FactoryBot.define do
  factory :plaid_institution do
    external_id { "MyString" }
    name { "MyString" }
    logo_base_64 { "MyText" }
    primary_color { "MyString" }
  end
end
