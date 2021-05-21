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
require 'rails_helper'

RSpec.describe AppMetric, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
