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
require 'rails_helper'

RSpec.describe FeatureAccess, type: :model do
  let(:feature) { create(:team_feature, name: 'paycheck_automation') }
  let(:account) { create(:account) }
  let(:team) { account.team }

  let(:subject) do
    build(
      :feature_access,
      owner: team,
      feature: feature,
      activated_at: Time.current
    )
  end

  describe 'associations' do
    it { should belong_to(:owner) }
    it { should belong_to(:feature) }
  end

  describe '#notify_user' do
    context 'for paycheck automation' do
      it 'creates an activity event for each team member' do
        expect { subject.notify_user }.to change { ActivityEvent.count }.by(2)
      end
    end

    context 'for other automations' do
      before { feature.update(name: 'smart_bills') }

      it 'doesnt create activity events' do
        expect { subject.notify_user }.to_not change(ActivityEvent, :count)
      end
    end
  end
end
