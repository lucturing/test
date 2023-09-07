# == Schema Information
#
# Table name: prompt_template_versions
#
#  id          :bigint           not null, primary key
#  description :string
#  prompt      :text
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
FactoryBot.define do
  factory :prompt_template_version do
    prompt { "MyText" }
    description { "MyString" }
  end
end
