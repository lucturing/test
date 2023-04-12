# == Schema Information
#
# Table name: users
#
#  id                            :bigint           not null, primary key
#  completed_onboarding_at       :datetime
#  demo                          :boolean          default(FALSE), not null
#  deprecated_features           :text             default([]), is an Array
#  failed_login_count            :integer          default(0)
#  failed_two_factor_code_count  :integer          default(0)
#  first_name_updated_at         :datetime
#  first_recent_failed_login_at  :datetime
#  fraud_synced_at               :datetime
#  is_cab                        :boolean          default(FALSE), not null
#  ivr_key_1                     :string
#  ivr_key_2                     :string
#  kyc_application_denied_at     :datetime
#  last_app_version              :integer
#  last_ip                       :string
#  locked_at                     :datetime
#  locked_by_type                :string
#  login_locked_at               :datetime
#  onboarding_status             :string
#  pending_partner_date_of_birth :date
#  pending_partner_first_name    :string
#  pending_partner_last_name     :string
#  pending_relationship_status   :string
#  preferences                   :jsonb            not null
#  previously_recorded_tp_ids    :jsonb            not null
#  reset_password_code           :integer
#  rotate_ivr_keys_at            :datetime
#  seen_ftes                     :text             default([]), is an Array
#  sent_love_note_at             :datetime
#  store_review_prompted_at      :datetime
#  team_name                     :string
#  temp_email                    :string
#  timezone                      :string
#  two_factor_code               :string
#  two_factor_code_issued_at     :datetime
#  user_type                     :string           default("primary"), not null
#  verification_code             :integer
#  verified_at                   :datetime
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  archived_tp_id                :string
#  archived_tp_person_id         :string
#  cached_global_id              :string
#  cohort_id                     :integer
#  concierge_id                  :integer
#  last_seen_content_update_id   :integer
#  locked_by_id                  :integer
#  pfm_user_id                   :integer          not null
#
# Indexes
#
#  index_users_on_archived_tp_id         (archived_tp_id)
#  index_users_on_archived_tp_person_id  (archived_tp_person_id)
#  index_users_on_cached_global_id       (cached_global_id)
#  index_users_on_cohort_id              (cohort_id)
#  index_users_on_concierge_id           (concierge_id)
#  index_users_on_fraud_synced_at        (fraud_synced_at)
#  index_users_on_ivr_key_1              (ivr_key_1)
#  index_users_on_ivr_key_2              (ivr_key_2)
#  index_users_on_locked_at              (locked_at)
#  index_users_on_pfm_user_id            (pfm_user_id) UNIQUE
#  index_users_on_temp_email             (temp_email)
#  index_users_on_verified_at            (verified_at)
#

require 'rails_helper'
require 'support/shared_examples/a_product_testable_model'

RSpec.describe User, type: :model do
  let(:user) { build(:user) }

  describe 'associations' do
    subject { create :user }
    it { should have_many(:features) }
    it { should have_many(:enabled_features) }

    describe 'active_referral_links' do
      let!(:link) { create :referral_link, owner: user }
      let!(:deactivated_link) do
        create :referral_link, :deactivated, owner: user
      end
      let!(:consumed_link) do
        create :referral_link, consumed_at: Time.current, owner: user
      end

      it 'only includes active referral links' do
        expect(user.active_referral_links).to contain_exactly(link)
      end
    end
  end

  it_behaves_like 'a product testable model' do
    subject { create :user }
  end

  describe '#login_locked?' do
    context 'login_locked_at is nil' do
      it 'is false' do
        expect(user.login_locked?).to be false
      end
    end

    context 'login_locked_at is > 30 mins ago' do
      before { user.login_locked_at = Time.now - 31.minutes }
      it 'is false' do
        expect(user.login_locked?).to be false
      end
    end

    context 'login_locked_at < 30 mins ago' do
      before { user.login_locked_at = Time.now - 1.minute }

      it 'is true' do
        expect(user.login_locked?).to be true
      end
    end
  end

  describe '#regenerate_two_factor_code' do
    let(:user) do
      create :user,
             two_factor_code: 'old_code',
             two_factor_code_issued_at: 2.days.ago
    end

    it 'populates User#two_factor_code' do
      Timecop.freeze(Time.current.beginning_of_minute) do
        user.regenerate_two_factor_code
        expect(user.two_factor_code.length).to eq 6
        expect(user.two_factor_code_issued_at).to eq Time.current
      end
    end
  end

  describe '#two_factor_code_expired?' do
    let!(:user) do
      create :user,
             two_factor_code: 'VALID_CODE',
             two_factor_code_issued_at: Time.current - 1.minute
    end
    it 'returns false if the code was issued recently' do
      expect(user.two_factor_code_expired?).to be false
    end

    it 'returns true if too much time has passed since issue' do
      Timecop.freeze(Time.current + 1.hour) do
        expect(user.two_factor_code_expired?).to be true
      end
    end
  end

  describe '#valid_two_factor_code?' do
    let!(:user) do
      create :user,
             two_factor_code: 'VALID_CODE',
             two_factor_code_issued_at: Time.current - 1.minute
    end

    it 'returns true if the code is a match and issued recently' do
      expect(user.valid_two_factor_code?('VALID_CODE')).to be true
    end

    it 'returns false if the code is not a match' do
      expect(user.valid_two_factor_code?('H4X0R')).to be false
    end

    it 'returns false if issued too long ago' do
      Timecop.freeze(Time.current + 1.hour) do
        expect(user.valid_two_factor_code?('VALID_CODE')).to be false
      end
    end

    it 'returns false if user login is locked' do
      user.update(login_locked_at: Time.current)
      Timecop.freeze(Time.current + 1.hour) do
        expect(user.valid_two_factor_code?('VALID_CODE')).to be false
      end
    end
  end

  describe '#record_failed_login' do
    context 'first attempt' do
      let(:user) { create :user }

      it 'sets the correct attributes' do
        Timecop.freeze(Time.now.beginning_of_minute) do
          expect { user.record_failed_login }.to change {
              [
                user.failed_login_count,
                user.first_recent_failed_login_at,
                user.login_locked_at
              ]
            }
            .from([0, nil, nil])
            .to([1, Time.now, nil])
        end
      end
    end

    context 'getting locked out' do
      let(:user) do
        create :user,
               failed_login_count: User::LOGIN_RETRY_LIMIT - 1,
               first_recent_failed_login_at: 20.minutes.ago,
               login_locked_at: nil
      end

      it 'resets the count & timestamp' do
        Timecop.freeze(Time.now.beginning_of_minute) do
          expect { user.record_failed_login }.to change {
              [
                user.failed_login_count,
                user.first_recent_failed_login_at,
                user.login_locked_at
              ]
            }
            .from([4, 20.minutes.ago, nil])
            .to([5, 20.minutes.ago, Time.now])
        end
      end
    end

    context 'trying again later' do
      let(:user) do
        create :user,
               failed_login_count: User::LOGIN_RETRY_LIMIT,
               first_recent_failed_login_at: 40.minutes.ago,
               login_locked_at: 35.minutes.ago
      end

      it 'resets the count & timestamp' do
        Timecop.freeze(Time.now.beginning_of_minute) do
          expect { user.record_failed_login }.to change {
              [
                user.failed_login_count,
                user.first_recent_failed_login_at,
                user.login_locked_at
              ]
            }
            .from([5, 40.minutes.ago, 35.minutes.ago])
            .to([1, Time.now, nil])
        end
      end
    end
  end

  describe '#set_pfm_flag' do
    it 'is called on create' do
      expect(user).to receive(:set_pfm_flag)
      user.save
    end

    it 'updates the pfm user roles' do
      expect(user.pfm_user.roles).to be_empty
      user.save
      expect(user.pfm_user.roles).to eq %w[joint_cards]
    end
  end

  describe '#log_creation' do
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

    it 'creates the profile' do
      expect(user.profile).to eq nil
      expect { user.save }.to change(user, :profile)
      expect(user.profile).to_not eq nil
    end
  end

  describe '#set_cohort' do
    let!(:cohort) { create(:cohort, features: %w[booyah], active: true) }

    it 'is set on create w/ the cohorts features' do
      expect(user).to receive(:set_cohort).and_call_original
      user.save
      expect(user.cohort).to eq cohort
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
          meta: {
            key: 'value'
          }
        )
      expect(evt.persisted?).to eq true
      expect(evt.event).to eq 'hi-there'
      expect(evt.event_at).to eq 1.month.ago.beginning_of_month
      expect(evt.meta).to eq({ 'key' => 'value' })
    end
  end

  describe '#mark_fte_seen' do
    before { user.update(seen_ftes: %w[a b c]) }
    it 'adds an FTE to the existing FTEs' do
      expect { user.mark_fte_seen('d') }.to change { user.reload.seen_ftes }
        .from(%w[a b c])
        .to(%w[a b c d])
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

  describe '#internal_status' do
    let!(:user) { create :user }

    it 'returns incomplete for a user with no account applications' do
      expect(user.internal_status).to eq 'incomplete'
    end

    it 'returns the account application status if the account application is present' do
      create(:account_application, status: 'manual_review').tap do |obj|
        obj.update(
          person_applications: [create(:person_application, user: user)]
        )
      end
      expect(user.internal_status).to eq 'manual_review'
    end

    it 'returns closed if the user has an account that is closed' do
      a = create(:account, closed_at: Time.now.utc)
      expect(a.users.first.internal_status).to eq 'closed'
    end

    it 'returns locked if the user has an account that is locked' do
      a = create(:account, tp_locked: true)
      expect(a.users.first.internal_status).to eq 'locked'
    end

    it 'returns active if the user has an active account' do
      a = create(:account)
      expect(a.users.first.internal_status).to eq 'active'
    end
  end

  describe '#formatted_timezone' do
    it 'returns nil if timezone is not set' do
      user.update(timezone: nil)
      expect(user.formatted_timezone).to eq nil
    end

    it 'returns a EDT zone if timezone is set and valid' do
      Timecop.freeze(DateTime.parse('2022-03-31 20:00:00 UTC')) do
        user.update(timezone: 'America/New_York')
        expect(user.formatted_timezone).to eq 'EDT'
      end
    end

    it 'returns a EST zone if timezone is set and valid' do
      Timecop.freeze(DateTime.parse('2022-03-01 20:00:00 UTC')) do
        user.update(timezone: 'America/New_York')
        expect(user.formatted_timezone).to eq 'EST'
      end
    end
  end

  describe '#default_team_id' do
    let(:user) { create :user }
    let(:miser_account) do
      create :account, bank_client: Vault::Client::TP_MISER_KEY
    end
    let(:fbo_account) do
      create :account, bank_client: Vault::Client::TP_FBO_KEY
    end

    context 'when user has only a team w/DDA account' do
      let!(:miser_team) do
        create :team, members: [user], accounts: [miser_account]
      end

      it 'returns the miser teams id' do
        expect(user.default_team_id).to eq miser_team.id
      end
    end

    context 'when user has only a team w/FBO account' do
      let!(:fbo_team) { create :team, members: [user], accounts: [fbo_account] }

      it 'returns the fbo teams id' do
        expect(user.default_team_id).to eq fbo_team.id
      end
    end

    context 'when user has two teams, one w/DDA & one w/FBO account' do
      let!(:miser_team) do
        create :team, members: [user], accounts: [miser_account]
      end
      let!(:fbo_team) { create :team, members: [user], accounts: [fbo_account] }

      it 'returns the miser teams id' do
        expect(user.default_team_id).to eq miser_team.id
      end
    end
  end

  describe '#active_product_tests' do
    let(:user) { create :user }
    let(:account) { create :account, owners: [user] }
    let!(:active_account_test) do
      create :product_test, :active, scope: :account
    end
    let!(:inactive_account_test) do
      create :product_test, :upcoming, scope: :account
    end
    let!(:active_user_test) { create :product_test, :active, scope: :user }
    let!(:inactive_user_test) { create :product_test, :expired, scope: :user }

    let!(:account_assignments) do
      [active_account_test, inactive_account_test].map do |test|
        create :product_test_assignment,
               participant: account,
               product_test: test
      end
    end
    let!(:user_assignments) do
      [active_user_test, inactive_user_test].map do |test|
        create :product_test_assignment, participant: user, product_test: test
      end
    end

    it 'includes active user level and account level tests' do
      expect(user.active_product_tests.pluck(:id)).to contain_exactly(
        account_assignments.first.id,
        user_assignments.first.id
      )
    end
  end

  describe '#showable_special_event' do
    let(:user) { create :user }

    context 'birthday' do
      before do
        user.profile.update!(
          date_of_birth:
            Date.parse("1986-#{Date.current.month}-#{Date.current.day}")
        )
      end

      context 'user has not seen event' do
        it 'returns the birthday event' do
          expect(user.showable_special_event).to eq 'birthday'
        end
      end

      context 'user has seen event' do
        before { user.set_seen_special_event('birthday') }

        it 'returns nothing' do
          expect(user.showable_special_event).to be nil
        end
      end

      context 'event override' do
        before { user.special_event_cache('override').set('valentines_day') }

        it 'returns the value of override event' do
          expect(user.showable_special_event).to eq 'valentines_day'
        end
      end
    end
  end

  describe '#referral_share_link' do
    let(:user) { create :user }
    let(:host_url) do
      ENV.fetch('ASKZETA_URL', 'https://askzeta.com').gsub(%r{\/+$}, '')
    end

    context 'user has an active referral link' do
      let!(:referral_link) do
        create :referral_link, slug: 'wow-a-banana', owner: user
      end

      it 'returns the correct link URL' do
        expect(user.referral_share_link).to eq "#{host_url}/invite/wow-a-banana"
      end
    end

    context 'user has an inactive referral link' do
      let!(:referral_link) do
        create :referral_link,
               slug: 'wow-a-banana',
               owner: user,
               deactivated_at: Time.current
      end

      it 'returns nil' do
        expect(user.referral_share_link).to eq nil
      end
    end

    context 'user has no referral link' do
      it 'returns nil' do
        expect(user.referral_share_link).to eq nil
      end
    end
  end

  describe 'prompt_store_review?' do
    let(:user) { create :user }

    context 'user has not been prompted and has no engagement data' do
      it 'returns false' do
        expect(user.prompt_store_review?).to be false
      end
    end

    context 'user has not been prompted and has unhappy engagement data' do
      let!(:engagement_profile) do
        create :engagement_profile,
               source: user,
               sent_wire_count: 1,
               support_comment_30_day_count: 15
      end

      it 'returns false' do
        expect(user.prompt_store_review?).to be false
      end
    end

    context 'user has not been prompted and has happy engagement data' do
      let!(:engagement_profile) do
        create :engagement_profile, source: user, sent_wire_count: 1
      end

      it 'returns true' do
        expect(user.prompt_store_review?).to be true
      end
    end

    context 'user has been prompted recently and has happy engagement data' do
      let!(:engagement_profile) do
        create :engagement_profile, source: user, sent_wire_count: 1
      end
      before { user.update(store_review_prompted_at: 30.days.ago) }

      it 'returns false' do
        expect(user.prompt_store_review?).to be false
      end
    end

    context 'user has been prompted a while ago and has happy engagement data' do
      let!(:engagement_profile) do
        create :engagement_profile, source: user, sent_wire_count: 1
      end
      before { user.update(store_review_prompted_at: 60.days.ago) }

      it 'returns true' do
        expect(user.prompt_store_review?).to be true
      end
    end
  end
end
