# == Schema Information
#
# Table name: system_features
#
#  id         :bigint           not null, primary key
#  feature    :string
#  value      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_system_features_on_feature  (feature)
#
FactoryBot.define do
  factory :system_feature do
    feature { "MyString" }
    value { "MyString" }
  end
end
