# == Schema Information
#
# Table name: documentation_requests
#
#  id                  :bigint           not null, primary key
#  completed_at        :datetime
#  docs_uploaded_at    :datetime
#  file_request_link   :string
#  internal_note       :string
#  reminder_sent_at    :datetime
#  requested_documents :text             default([]), is an Array
#  sent_at             :datetime
#  source_type         :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  companion_id        :integer
#  folder_id           :string
#  source_id           :bigint
#  user_id             :bigint           not null
#
# Indexes
#
#  index_documentation_requests_on_companion_id               (companion_id)
#  index_documentation_requests_on_source_type_and_source_id  (source_type,source_id) UNIQUE
#  index_documentation_requests_on_user_id                    (user_id)
#
FactoryBot.define do
  factory :documentation_request do
    association :user
    source { create :person_application, user: user }

    trait :with_folder_id do
      folder_id { SecureRandom.hex }
    end
  end
end
