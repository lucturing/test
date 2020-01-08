# == Schema Information
#
# Table name: account_applications
#
#  id                   :bigint           not null, primary key
#  profile_snapshot     :jsonb
#  response             :string
#  response_status_code :string
#  response_timestamp   :datetime
#  status               :string           default("pending"), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  external_id          :uuid             not null
#  product_id           :integer          not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_account_applications_on_status   (status)
#  index_account_applications_on_user_id  (user_id)
#

FactoryBot.define do
  factory :account_application do
    user { create(:user) }
    product { create(:product) }
  end
end
