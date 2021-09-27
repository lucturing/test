# == Schema Information
#
# Table name: error_logs
#
#  id          :bigint           not null, primary key
#  data        :jsonb            not null
#  escalation  :string           default("none"), not null
#  location    :string
#  message     :text             not null
#  no_notify   :boolean          default(FALSE)
#  reviewed_at :datetime
#  source_type :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  source_id   :integer
#
# Indexes
#
#  index_error_logs_on_reviewed_at                (reviewed_at)
#  index_error_logs_on_source_id_and_source_type  (source_id,source_type)
#
FactoryBot.define do
  factory :error_log do
    source_id { 1 }
    source_type { "MyString" }
    message { "MyString" }
    location { "MyString" }
    reviewed_at { "2020-10-07 18:32:27" }
  end
end
