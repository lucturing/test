# == Schema Information
#
# Table name: monitoring_enrollments
#
#  id            :bigint           not null, primary key
#  client        :string
#  enrolled_at   :datetime
#  monitor_type  :string
#  ref_type      :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  enrollment_id :string
#  ref_id        :bigint           not null
#  user_id       :bigint           not null
#
# Indexes
#
#  index_monitoring_enrollments_on_ref                   (ref_type,ref_id)
#  index_monitoring_enrollments_on_type_user_and_client  (user_id,monitor_type,client) UNIQUE
#  index_monitoring_enrollments_on_user_id               (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :monitoring_enrollment do
    user { nil }
    client { "MyString" }
    enrollment_id { "MyString" }
    enrolled_at { "2022-11-16 10:20:52" }
    monitor_type { "MyString" }
    ref { nil }
  end
end
