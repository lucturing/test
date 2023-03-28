# == Schema Information
#
# Table name: fake_generators
#
#  id           :bigint           not null, primary key
#  job_data     :jsonb
#  job_type     :string
#  processed_at :datetime
#  result_data  :jsonb
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
FactoryBot.define do
  factory :fake_generator do
    job_type { "MyString" }
    job_data { "" }
    result_data { "" }
    processed_at { "2023-03-28 15:25:32" }
  end
end
