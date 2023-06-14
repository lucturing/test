# == Schema Information
#
# Table name: features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  type        :string           default("UserFeature"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_features_on_name  (name) UNIQUE
#
require 'rails_helper'

RSpec.describe UserFeature, type: :model do
  let(:user) { create :user }
  subject { create :user_feature, name: described_class::PERSONAL_ACCOUNT }

  describe 'associations' do
    it { should have_many(:users) }
    it { should have_many(:teams) }
  end
end
