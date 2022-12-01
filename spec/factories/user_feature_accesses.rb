# == Schema Information
#
# Table name: user_feature_accesses
#
#  id              :bigint           not null, primary key
#  activated_at    :datetime
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  admin_id        :bigint
#  user_feature_id :bigint           not null
#  user_id         :bigint           not null
#
# Indexes
#
#  index_user_feature_accesses_on_admin_id                     (admin_id)
#  index_user_feature_accesses_on_user_feature_id              (user_feature_id)
#  index_user_feature_accesses_on_user_id                      (user_id)
#  index_user_feature_accesses_on_user_id_and_user_feature_id  (user_id,user_feature_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_feature_id => user_features.id)
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :user_feature_access do
    user { nil }
    user_feature { nil }
    activated_at { "2022-11-16 16:16:48" }
    admin { nil }
  end
end
