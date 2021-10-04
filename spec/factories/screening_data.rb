# == Schema Information
#
# Table name: screening_data
#
#  id           :bigint           not null, primary key
#  code         :string           not null
#  level        :string           not null
#  reason_codes :text             default([]), not null, is an Array
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer          not null
#
# Indexes
#
#  index_screening_data_on_user_id                     (user_id)
#  index_screening_data_on_user_id_and_code_and_level  (user_id,code,level) UNIQUE
#
FactoryBot.define do
  factory :screening_datum do
    user_id { 1 }
    code { "MyString" }
    level { "MyString" }
    reason_codes { "MyString" }
  end
end
