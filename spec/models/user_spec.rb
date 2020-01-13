# == Schema Information
#
# Table name: users
#
#  id                          :bigint           not null, primary key
#  completed_onboarding_at     :datetime
#  pending_partner_first_name  :string
#  pending_partner_last_name   :string
#  pending_relationship_status :string
#  user_type                   :string           default("primary"), not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  pfm_user_id                 :integer          not null
#
# Indexes
#
#  index_users_on_pfm_user_id  (pfm_user_id)
#

require 'rails_helper'

RSpec.describe User, type: :model do
  describe '#factory_associations' do
    let(:user) { build(:user) }

    it 'creates a profile object when created' do
      expect(user.profile).to be_nil
      user.save!
      expect(user.profile).to be_present
    end

    it 'doesnt create another profile if called again' do
      user.save!
      expect(user.profile).to be_present
      expect{ user.factory_associations }.to_not change(user, :profile)
    end

    it 'is not called on non-creation saving' do
      expect(user).to receive(:factory_associations)
      user.save!
      expect(user).to_not receive(:factory_associations)
      user.save
    end
  end

  describe '#reportable_identity' do
    let(:user) { create(:user) }

    it 'creates a new identity if one doesnt already exist' do
      expect(user.pfm_user.reportable_identity).to eq nil
      expect{ user.reportable_identity }.to change(Reportable::Identity, :count).by(1)
      expect(user.reportable_identity).to be_present
    end

    it 'returns an existing identity if one exists' do
      id = user.reportable_identity
      user.reload
      expect(user.reportable_identity.id).to eq id.id
    end
  end

  describe '#track_event' do
    let(:user) { create(:user) }

    it 'expects an event argument' do
      expect{ user.track_event }.to raise_error ArgumentError
      expect{ user.track_event(event: 'hi-there') }.to_not raise_error
    end

    it 'creates a reportable event for the identity' do
      evt = user.track_event(
        event: 'hi-there',
        event_at: 1.month.ago.beginning_of_month,
        meta: { key: 'value' }
      )
      expect(evt.persisted?).to eq true
      expect(evt.event).to eq 'hi-there'
      expect(evt.event_at).to eq 1.month.ago.beginning_of_month
      expect(evt.meta).to eq({ 'key' => 'value' })
    end
  end
end
