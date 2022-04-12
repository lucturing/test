# == Schema Information
#
# Table name: push_notification_logs
#
#  id             :bigint           not null, primary key
#  payload        :jsonb            not null
#  receipt        :jsonb
#  response       :jsonb            not null
#  token          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  push_rollup_id :integer
#

FactoryBot.define do
  factory :push_notification_log do
    payload { '' }
    response { '' }
    token { "Exponent_#{SecureRandom.hex(5)}" }
  end
end
