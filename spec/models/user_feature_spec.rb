# == Schema Information
#
# Table name: user_features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_user_features_on_name  (name) UNIQUE
#
require 'rails_helper'

RSpec.describe UserFeature, type: :model do
  let(:user) { create :user }
  subject { create :user_feature, name: described_class::PERSONAL_ACCOUNT }

  describe 'associations' do
    it { should have_many(:users) }
    it { should have_many(:enabled_users) }
  end

  describe '#enable_for' do
    context 'user has an active user_feature_access' do
      let!(:existing) do
        create :user_feature_access,
               user: user,
               user_feature: subject,
               activated_at: Time.current
      end

      it 'makes no changes' do
        expect { subject.enable_for(user: user) }.to_not(
          change { [UserFeatureAccess.count, existing.reload.attributes] }
        )
      end

      it 'does not email the user' do
        expect(PersonalAccountMailer).to_not receive(:allow_list_enabled)
        subject.enable_for(user: user)
      end
    end

    context 'user has an inactive user_feature_access' do
      let!(:existing) do
        create :user_feature_access,
               user: user,
               user_feature: subject,
               activated_at: nil
      end

      it 'updates the record to active' do
        expect { subject.enable_for(user: user) }.to(
          change { existing.reload.activated_at }.from(nil).to(a_kind_of(Time))
        )
      end

      it 'emails the user' do
        expect(PersonalAccountMailer).to receive(:allow_list_enabled)
          .with(user: user) { double(deliver: true) }
        subject.enable_for(user: user)
      end

      context 'user has already been emailed' do
        let!(:key) do
          create(
            :idempotency_key,
            key:
              "#{described_class::PERSONAL_ACCOUNT}-enabled-for-user-#{user.id}"
          )
        end

        it 'does not email the user' do
          expect(PersonalAccountMailer).to_not receive(:allow_list_enabled)
          subject.enable_for(user: user)
        end
      end

      context 'user has a personal account already' do
        let!(:account) { create(:account, :individual, owners: [user]) }

        it 'does not email the user' do
          expect(PersonalAccountMailer).to_not receive(:allow_list_enabled)
          subject.enable_for(user: user)
        end
      end
    end

    context 'user has no user_feature_access' do
      it 'creates the record in an active state' do
        expect { subject.enable_for(user: user) }.to(
          change { subject.enabled_users.last }.from(nil).to(user)
        )
      end

      it 'emails the user' do
        expect(PersonalAccountMailer).to receive(:allow_list_enabled)
          .with(user: user) { double(deliver: true) }
        subject.enable_for(user: user)
      end
    end
  end

  describe '#disable_for' do
    context 'user has an active user_feature_access' do
      let!(:existing) do
        create :user_feature_access,
               user: user,
               user_feature: subject,
               activated_at: Time.current
      end

      it 'deactivates the record' do
        expect { subject.disable_for(user: user) }.to(
          change { existing.reload.activated_at }.from(a_kind_of(Time)).to(nil)
        )
      end
    end

    context 'user has an inactive user_feature_access' do
      let!(:existing) do
        create :user_feature_access,
               user: user,
               user_feature: subject,
               activated_at: nil
      end

      it 'makes no changes' do
        expect { subject.disable_for(user: user) }.to_not(
          change { [UserFeatureAccess.count, existing.reload.attributes] }
        )
      end
    end

    context 'user has no user_feature_access' do
      it 'makes no changes' do
        expect { subject.disable_for(user: user) }.to_not(
          change { UserFeatureAccess.count }
        )
      end
    end
  end

  describe '#enabled_for?' do
    it 'is true when the user has an active user_feature_access' do
      create :user_feature_access,
             user: user,
             user_feature: subject,
             activated_at: Time.current
      expect(subject.enabled_for?(user: user)).to be true
    end

    it 'is false when the user has an inactive user_feature_access' do
      create :user_feature_access,
             user: user,
             user_feature: subject,
             activated_at: nil
      expect(subject.enabled_for?(user: user)).to be false
    end

    it 'is false when the user has no user_feature_access' do
      expect(subject.enabled_for?(user: user)).to be false
    end
  end
end
