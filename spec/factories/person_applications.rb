# == Schema Information
#
# Table name: person_applications
#
#  id                     :bigint           not null, primary key
#  awaiting_documentation :boolean          default(FALSE)
#  bank_client            :string           default("miser"), not null
#  submitted_at           :datetime
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  external_id            :string
#  user_id                :integer          not null
#
# Indexes
#
#  index_person_applications_on_external_id  (external_id)
#  index_person_applications_on_user_id      (user_id)
#
FactoryBot.define do
  factory :person_application do
    user_id { 1 }
    external_id { 1 }
    submitted_at { "2021-06-01 15:26:12" }
    bank_client { "MyString" }
  end
end
