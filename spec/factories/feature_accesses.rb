# == Schema Information
#
# Table name: feature_accesses
#
#  id           :bigint           not null, primary key
#  activated_at :datetime
#  owner_type   :string           default("User"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  admin_id     :bigint
#  feature_id   :bigint           not null
#  owner_id     :bigint           not null
#
# Indexes
#
#  feature-access-uniq                                (owner_id,owner_type,feature_id) UNIQUE
#  index_feature_accesses_on_admin_id                 (admin_id)
#  index_feature_accesses_on_feature_id               (feature_id)
#  index_feature_accesses_on_owner_id                 (owner_id)
#  index_feature_accesses_on_owner_id_and_owner_type  (owner_id,owner_type)
#
# Foreign Keys
#
#  fk_rails_...  (feature_id => features.id)
#
FactoryBot.define do
  factory :feature_access do
    owner { nil }
    feature { nil }
    activated_at { Time.current }
    admin { nil }
  end
end
