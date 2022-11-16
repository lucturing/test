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
require 'rails_helper'

RSpec.describe UserFeatureAccess, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:user_feature) }
  end
end
