# == Schema Information
#
# Table name: webhook_records
#
#  id         :bigint           not null, primary key
#  params     :jsonb
#  source     :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

FactoryBot.define do
  factory :webhook_record do
    params { "" }
    source { "MyString" }
  end
end
