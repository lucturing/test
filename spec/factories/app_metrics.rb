# == Schema Information
#
# Table name: app_metrics
#
#  id         :bigint           not null, primary key
#  ends_at    :datetime         not null
#  metrics    :jsonb            not null
#  range      :string           default("day"), not null
#  starts_at  :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_app_metrics_on_range_and_starts_at_and_ends_at  (range,starts_at,ends_at)
#
FactoryBot.define do
  factory :app_metric do
    range { "MyString" }
    starts_at { "2021-05-21 10:58:41" }
    ends_at { "2021-05-21 10:58:41" }
    metrics { "" }
  end
end
