# == Schema Information
#
# Table name: users
#
#  id                          :bigint           not null, primary key
#  completed_onboarding_at     :datetime
#  pending_partner_first_name  :string
#  pending_partner_last_name   :string
#  pending_relationship_status :string
#  push_balance_updates        :boolean          default(FALSE), not null
#  push_new_charges            :boolean          default(FALSE), not null
#  push_partner_alerts         :boolean          default(FALSE), not null
#  reset_password_code         :integer
#  seen_ftes                   :text             default([]), is an Array
#  team_name                   :string
#  user_type                   :string           default("primary"), not null
#  verification_code           :integer
#  verified_at                 :datetime
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  pfm_user_id                 :integer          not null
#
# Indexes
#
#  index_users_on_activated_on                       (activated_on)
#  index_users_on_activated_on_and_referral_link_id  (activated_on,referral_link_id)
#  index_users_on_coach_id                           (coach_id)
#  index_users_on_delete_after                       (delete_after)
#  index_users_on_do_not_email                       (do_not_email)
#  index_users_on_email                              (email) UNIQUE
#  index_users_on_merge_type                         (merge_type)
#  index_users_on_mobile_first_sign_in               (mobile_first_sign_in)
#  index_users_on_phone_number                       (phone_number)
#  index_users_on_received_churned_mailer_at         (received_churned_mailer_at)
#  index_users_on_referral_link_id                   (referral_link_id)
#  index_users_on_reset_password_token               (reset_password_token) UNIQUE
#  index_users_on_rules_pending_run                  (rules_pending_run)
#  index_users_on_rules_running                      (rules_running)
#  index_users_on_settings                           (settings) USING gin
#  index_users_on_stripe_customer_id                 (stripe_customer_id)
#  index_users_on_vip_expires_at                     (vip_expires_at)
#

require 'rails_helper'

RSpec.describe User, type: :model do
  describe '#log_creation' do
    let(:user) { build(:user) }

    it 'is called on create' do
      expect(user).to receive(:log_creation)
      user.save
    end

    it 'is not called on non-creation saving' do
      expect(user).to receive(:log_creation)
      user.save!
      expect(user).to_not receive(:log_creation)
      user.save
    end

    it 'logs the event' do
      expect { user.save }.to change(ActivityEvent, :count).by(1)
      expect(user.activity_events.first.event).to eq 'user_created'
    end
  end

  describe '#reportable_identity' do
    let(:user) { create(:user) }

    it 'creates a new identity if one doesnt already exist' do
      expect(user.pfm_user.reportable_identity).to eq nil
      expect { user.reportable_identity }.to change(
        Reportable::Identity,
        :count
      ).by(1)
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
      expect { user.track_event }.to raise_error ArgumentError
      expect { user.track_event(event: 'hi-there') }.to_not raise_error
    end

    it 'creates a reportable event for the identity' do
      evt =
        user.track_event(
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

  describe '#set_verification_code' do
    it 'is called on create' do
      user = build(:user)
      expect(user).to receive(:set_verification_code)
      user.save
    end

    it 'is not called on normal save' do
      user = create(:user)
      expect(user).to_not receive(:set_verification_code)
      user.update(completed_onboarding_at: Time.now.utc)
    end

    it 'sets the verification code for the user' do
      user = build(:user)
      expect(user.verification_code).to eq nil
      user.save
      expect(user.verification_code).to_not eq nil
    end
  end
end
