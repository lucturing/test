# == Schema Information
#
# Table name: statements
#
#  id                         :bigint           not null, primary key
#  access_token               :string
#  date                       :date             not null
#  external_url               :string
#  name                       :string
#  original_url               :string
#  processed_notifications_at :datetime
#  scope                      :string           not null
#  url                        :string           not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer          not null
#
# Indexes
#
#  index_statements_on_access_token                   (access_token)
#  index_statements_on_account_id_and_date_and_scope  (account_id,date,scope) UNIQUE
#
FactoryBot.define do
  factory :statement do
    url { 'https://www.askzeta.com' }
    account { create(:account) }
    scope { 'monthly' }
    date { Date.current.beginning_of_month }
  end
end
