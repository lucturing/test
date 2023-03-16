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

  describe '#enable_for' do
    context 'user has an active feature_access' do
      let!(:existing) do
        create :feature_access,
               owner: user,
               feature: subject,
               activated_at: Time.current
      end

      it 'makes no changes' do
        expect { subject.enable_for(owner: user) }.to_not(
          change { [FeatureAccess.count, existing.reload.attributes] }
        )
      end
    end

    context 'user has an inactive feature_access' do
      let!(:existing) do
        create :feature_access, owner: user, feature: subject, activated_at: nil
      end

      it 'updates the record to active' do
        expect { subject.enable_for(owner: user) }.to(
          change { existing.reload.activated_at }.from(nil).to(a_kind_of(Time))
        )
      end
    end

    context 'user has no feature_access' do
      it 'creates the record in an active state' do
        expect { subject.enable_for(owner: user) }.to(
          change { subject.enabled_users.last }.from(nil).to(user)
        )
      end
    end
  end

  describe '#disable_for' do
    context 'user has an active feature_access' do
      let!(:existing) do
        create :feature_access,
               owner: user,
               feature: subject,
               activated_at: Time.current
      end

      it 'deactivates the record' do
        expect { subject.disable_for(owner: user) }.to(
          change { existing.reload.activated_at }.from(a_kind_of(Time)).to(nil)
        )
      end
    end

    context 'user has an inactive feature_access' do
      let!(:existing) do
        create :feature_access, owner: user, feature: subject, activated_at: nil
      end

      it 'makes no changes' do
        expect { subject.disable_for(owner: user) }.to_not(
          change { [FeatureAccess.count, existing.reload.attributes] }
        )
      end
    end

    context 'user has no feature_access' do
      it 'makes no changes' do
        expect { subject.disable_for(owner: user) }.to_not(
          change { FeatureAccess.count }
        )
      end
    end
  end

  describe '#enabled_for?' do
    it 'is true when the user has an active feature_access' do
      create :feature_access,
             owner: user,
             feature: subject,
             activated_at: Time.current
      expect(subject.enabled_for?(owner: user)).to be true
    end

    it 'is false when the user has an inactive feature_access' do
      create :feature_access, owner: user, feature: subject, activated_at: nil
      expect(subject.enabled_for?(owner: user)).to be false
    end

    it 'is false when the user has no feature_access' do
      expect(subject.enabled_for?(owner: user)).to be false
    end
  end
end
