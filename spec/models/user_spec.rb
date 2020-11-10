# == Schema Information
#
# Table name: users
#
#  id                                      :bigint           not null, primary key
#  activated_on                            :datetime
#  actual_transaction_categories           :text             default([]), is an Array
#  age                                     :integer
#  anniversary                             :datetime
#  auto_split_shared_personal_transactions :boolean          default(FALSE), not null
#  bill_name_blacklist                     :text             default([]), not null, is an Array
#  ca_ccpa_opt_out_at                      :datetime
#  city                                    :string
#  claim_token                             :string
#  claimed_on                              :datetime
#  claimed_referral_count                  :integer          default(0), not null
#  cohort_name                             :string
#  concierge_enabled_at                    :datetime
#  current_sign_in_at                      :datetime
#  current_sign_in_ip                      :inet
#  delete_after                            :datetime
#  do_not_email                            :boolean          default(FALSE)
#  email                                   :string
#  enabled_features                        :text             default([]), is an Array
#  encrypted_password                      :string           default(""), not null
#  env_initialized_on                      :datetime
#  failed_attempts                         :integer
#  first_name                              :string
#  frequently_used_categories              :string           default([]), is an Array
#  gender                                  :string
#  include_partner_budget_in_plan          :boolean          default(FALSE), not null
#  include_shared_in_personal              :boolean          default(FALSE)
#  last_name                               :string
#  last_sign_in_at                         :datetime
#  last_sign_in_ip                         :inet
#  locked_at                               :datetime
#  mark_for_deletion                       :boolean          default(FALSE)
#  merge_type                              :string
#  mobile_first_sign_in                    :datetime
#  mobile_login_count                      :integer          default(0)
#  mobile_type                             :string
#  mobile_verified_on                      :datetime
#  nv_sb_220_opt_out_at                    :datetime
#  personal_budget_viewable                :boolean          default(FALSE), not null
#  phone_number                            :string
#  power_user                              :boolean          default(FALSE)
#  profile                                 :hstore           not null
#  push_settings                           :jsonb
#  received_churned_mailer_at              :datetime
#  remember_created_at                     :datetime
#  reset_password_sent_at                  :datetime
#  reset_password_token                    :string
#  roles                                   :text             default([]), is an Array
#  rules_pending_run                       :boolean          default(FALSE)
#  rules_running                           :boolean          default(FALSE), not null
#  session_count                           :integer
#  settings                                :jsonb            not null
#  shared_split                            :integer          default(0)
#  sign_in_count                           :integer          default(0), not null
#  sourced_from                            :string
#  sourced_from_specify                    :string
#  state                                   :string
#  tfr_setting                             :string           default("default"), not null
#  unlock_token                            :string
#  verified_on                             :datetime
#  vip_enabled_at                          :datetime
#  vip_expires_at                          :datetime
#  zip_code                                :string
#  created_at                              :datetime         not null
#  updated_at                              :datetime         not null
#  coach_id                                :integer
#  referral_link_id                        :integer
#  stripe_customer_id                      :string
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
      user.pfm_user.reportable_identity.destroy
      expect(user.reload.pfm_user.reportable_identity).to eq nil
      expect { user.reportable_identity }.to change(PfmIdentity, :count).by(1)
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
