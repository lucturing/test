# == Schema Information
#
# Table name: app_review_requests
#
#  id                :bigint           not null, primary key
#  modality          :string
#  processed_at      :datetime
#  processing_errors :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  user_id           :bigint           not null
#
# Indexes
#
#  index_app_review_requests_on_user_id  (user_id) UNIQUE
#
FactoryBot.define do
  factory :app_review_request do
    association(:user)
  end
end
