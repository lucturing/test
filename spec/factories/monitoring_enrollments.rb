# == Schema Information
#
# Table name: monitoring_enrollments
#
#  id            :bigint           not null, primary key
#  client        :string
#  enrolled_at   :datetime
#  monitor_type  :string
#  owner_type    :string           default("User"), not null
#  ref_type      :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  enrollment_id :string
#  owner_id      :bigint           not null
#  ref_id        :bigint
#
# Indexes
#
#  index_monitoring_enrollments_on_owner_id_and_owner_type  (owner_id,owner_type)
#  index_monitoring_enrollments_on_ref                      (ref_type,ref_id)
#  index_monitoring_enrollments_on_type_user_and_client     (owner_id,owner_type,monitor_type,client) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (owner_id => users.id)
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
