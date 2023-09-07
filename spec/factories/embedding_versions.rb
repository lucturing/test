# == Schema Information
#
# Table name: embedding_versions
#
#  id          :bigint           not null, primary key
#  description :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
FactoryBot.define do
  factory :embedding_version do
    description { "MyString" }
  end
end
