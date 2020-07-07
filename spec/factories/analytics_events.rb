# == Schema Information
#
# Table name: analytics_events
#
#  id                     :bigint           not null, primary key
#  data                   :jsonb            not null
#  ip_address             :string
#  name                   :string           not null
#  processed_at           :datetime
#  source                 :string
#  target                 :string           default("system"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  reportable_identity_id :integer          not null
#
# Indexes
#
#  index_analytics_events_on_reportable_identity_id  (reportable_identity_id)
#
FactoryBot.define do
  factory :analytics_event do
    name { 'MyString' }
  end
end
