# == Schema Information
#
# Table name: survey_responses
#
#  id             :bigint           not null, primary key
#  dismissed      :boolean          default(FALSE)
#  results        :jsonb
#  survey_version :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  user_id        :bigint
#
# Indexes
#
#  index_survey_responses_on_user_id  (user_id)
#
FactoryBot.define do
  factory :survey_response do
    survey_version { 'pmf_1' }
    association(:user)

    trait :with_results do
      results { [{ prompt: 'do you like sushi', answer: 5 }].to_json }
    end
  end
end
