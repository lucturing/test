# == Schema Information
#
# Table name: analytics_profiles
#
#  id                    :bigint           not null, primary key
#  claimed_invitation_at :datetime
#  invited_partner_at    :datetime
#  last_synced_at        :datetime
#  signup_flow           :string
#  signup_modality       :string
#  sync_target           :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  external_id           :string           not null
#  user_id               :integer          not null
#
# Indexes
#
#  index_analytics_profiles_on_external_id              (external_id) UNIQUE
#  index_analytics_profiles_on_user_id                  (user_id)
#  index_analytics_profiles_on_user_id_and_sync_target  (user_id,sync_target) UNIQUE
#
require 'rails_helper'

RSpec.describe AnalyticsProfile, type: :model do
  describe '#update_if_nil' do
    let(:profile) do
      create :analytics_profile, user: create(:user), signup_flow: 'invite'
    end

    it 'only updates nil fields' do
      profile.update_if_nil(signup_modality: 'web', signup_flow: 'primary')
      expect(profile).to have_attributes(
        signup_modality: 'web',
        signup_flow: 'invite'
      )
    end
  end
end
