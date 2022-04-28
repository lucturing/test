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
    survey_version { %w[pmf_1 pmf_2].sample }
    association(:user)

    trait :with_results do
      results do
        [
          {
            'order': '1',
            'prompt':
              'How would you feel if you could no longer use Zeta Joint Cards?',
            'answer': 'Very disappointed'
          },
          {
            'order': '2',
            'prompt':
              'What type of people do you think would most benefit from Zeta Joint Cards?',
            'answer': 'Couples who wanna manage their money easy'
          },
          {
            'order': '3',
            'prompt':
              'What is the main benefit you receive from your app and/or card?',
            'answer': 'Easy management and visibility of funds'
          },
          {
            'order': '4',
            'prompt': 'How can we improve your shared banking experience?',
            'answer': 'Keep building cool features and improving android'
          }
        ]
      end
    end
  end
end
