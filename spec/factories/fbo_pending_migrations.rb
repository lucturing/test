# == Schema Information
#
# Table name: fbo_pending_migrations
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  completed_at             :datetime
#  date_of_birth            :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  status                   :string           default("unstarted"), not null
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  user_id                  :bigint
#
# Indexes
#
#  index_fbo_pending_migrations_on_user_id  (user_id)
#

FactoryBot.define do
  factory :fbo_pending_migration do
    association(:user)
    association(:account)

    trait :opted_in do
      completed_at { Time.current }
      ssn_token { "tkn_#{SecureRandom.hex(4)}" }
      ssn_last_4 { (SecureRandom.rand).to_s.last(4) }
    end
  end
end
