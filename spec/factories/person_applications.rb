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
#  index_person_applications_on_awaiting_documentation  (awaiting_documentation)
#  index_person_applications_on_external_id             (external_id)
#  index_person_applications_on_user_id                 (user_id)
#
FactoryBot.define do
  factory :person_application do
    association(:user)
    external_id { "apsn_#{SecureRandom.hex}" }
  end
end
