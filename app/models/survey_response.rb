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
class SurveyResponse < ApplicationRecord
  enum survey_version: { pmf_1: 'pmf_1', pmf_2: 'pmf_2' }
  belongs_to :user

  after_create :touch_user

  def touch_user
    user.touch_analytics
  end
end
