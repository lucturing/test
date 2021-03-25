FactoryBot.define do
  factory :survey_response do
    survey_version { 'PMF.1' }
    association(:user)

    trait :with_results do
      results { [{ prompt: 'do you like sushi', answer: 5 }].to_json }
    end
  end
end
