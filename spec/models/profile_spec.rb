# == Schema Information
#
# Table name: profiles
#
#  id                          :bigint           not null, primary key
#  address_updated_at          :datetime
#  anniversary                 :date
#  citizenship                 :string
#  city                        :string
#  date_of_birth               :date
#  dec_2021_attestation_at     :datetime
#  individual_annual_income    :string
#  june_2022_attested_at       :datetime
#  legal_first_name            :string
#  mailing_city                :string
#  mailing_state               :string
#  mailing_street_address_1    :string
#  mailing_street_address_2    :string
#  mailing_zipcode             :string
#  occupation                  :string
#  pay_frequency               :string
#  rdc_jan_2022_attestation_at :datetime
#  source_of_income            :string
#  ssn                         :binary
#  ssn_iv                      :binary
#  ssn_key                     :binary
#  ssn_last_4                  :string
#  ssn_token                   :string
#  state                       :string
#  street_address_1            :string
#  street_address_2            :string
#  zipcode                     :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  user_id                     :integer          not null
#
# Indexes
#
#  index_profiles_on_june_2022_attested_at  (june_2022_attested_at)
#  index_profiles_on_user_id                (user_id) UNIQUE
#

require 'rails_helper'

RSpec.describe Profile, type: :model do
  let!(:user) do
    create(:user, profile: build(:profile, skip_ssn_revocation: false))
  end
  let!(:profile) { user.profile }

  it { should validate_presence_of(:user_id) }
  it { should have_one(:avatar) }

  describe 'ssn_token change' do
    context 'on create' do
      it 'does not call TokenId::Ssn.delete_idempotency' do
        expect(TokenId::Ssn).to_not receive(:delete_idempotency)
        profile.ssn_token = 'tkn_wow'
        profile.save!
      end
    end

    context 'on setting SSN token from nil' do
      it 'does not call TokenId::Ssn.delete_idempotency' do
        profile.save
        expect(TokenId::Ssn).to_not receive(:delete_idempotency)
        profile.update!(ssn_token: 'tkn_new_and_shiny')
      end
    end

    context 'on setting SSN token to nil from value' do
      it 'calls TokenId::Ssn.delete_idempotency' do
        profile.ssn_token = 'tkn_lol'
        profile.save
        expect(TokenId::Ssn).to receive(:delete_idempotency).with(
          token: 'tkn_lol',
          idempotency_key: user.universal_id
        )
        profile.update!(ssn_token: nil)
      end
    end

    context 'on setting SSN token to value from other value' do
      it 'calls TokenId::Ssn.delete_idempotency' do
        profile.ssn_token = 'tkn_lol'
        profile.save
        expect(TokenId::Ssn).to receive(:delete_idempotency).with(
          token: 'tkn_lol',
          idempotency_key: user.universal_id
        )
        profile.update!(ssn_token: 'tkn_new_and_shiny')
      end
    end

    context 'with an API error' do
      it 'creates an error log' do
        profile.ssn_token = 'tkn_lol'
        profile.save
        expect(TokenId::Ssn).to receive(:delete_idempotency)
          .with(token: 'tkn_lol', idempotency_key: user.universal_id)
          .and_raise(TokenId::Ssn::ApiFailure, 'No API for you.')

        expect { profile.update!(ssn_token: 'tkn_new_and_shiny') }.to(
          change { ErrorLog.last }
            .from(nil)
            .to(
              an_object_having_attributes(
                source: profile,
                message: 'Could not release SSN token',
                location: "#{described_class}#release_last_ssn",
                data: {
                  'old_token' => 'tkn_lol',
                  'error_message' => 'No API for you.',
                  'error_class' => 'TokenId::Ssn::ApiFailure'
                }
              )
            )
        )
      end
    end
  end

  describe '#avatar' do
    let!(:avatar) { create(:asset, creator: user, parent: profile) }

    it 'is nil once deleted' do
      expect(profile.avatar).to eq(avatar)
      avatar.update!(deleted_at: Time.current)
      expect(profile.reload.avatar).to be nil
    end
  end

  describe '#editable?' do
    context 'when user has no accounts' do
      it 'returns true' do
        expect(profile.editable?).to be true
      end
    end

    context 'when user has no accounts, but has applied' do
      let!(:person_application) { create :person_application, user: user }

      it 'returns false' do
        expect(profile.editable?).to be false
      end
    end

    context 'when all banks have at least one user account > 30 days old' do
      let!(:accounts) do
        [
          create(:account, created_at: 31.days.ago, owners: [user]),
          create(
            :account,
            created_at: 1.days.ago,
            owners: [user, create(:user)]
          ),
          create(:account, :miser, created_at: 31.days.ago, owners: [user])
        ]
      end

      it 'returns true' do
        expect(profile.editable?).to be true
      end
    end

    context 'when any banks have no user accounts > 30 days old' do
      let!(:accounts) do
        [
          create(:account, created_at: 5.days.ago, owners: [user]),
          create(:account, :miser, created_at: 31.days.ago, owners: [user])
        ]
      end

      it 'returns false' do
        expect(profile.editable?).to be false
      end
    end
  end

  describe '#run_account_feature_enabler' do
    it 'is called when saving the attestation date' do
      expect(profile).to receive(:run_account_feature_enabler)
      profile.update(dec_2021_attestation_at: Time.current)
    end

    it 'runs the featuregate updater for each account' do
      a = create(:account)
      expect(profile.user).to receive(:accounts).and_return [a]
      upd = Accounts::FeatureGate::Updater.new(account: a)
      expect(upd).to receive(:process)
      expect(Accounts::FeatureGate::Updater).to receive(:new).with(
        account: a
      ).and_return upd
      profile.run_account_feature_enabler
    end
  end

  describe '#decrypted_ssn' do
    context 'no ssn is set' do
      it 'returns nil if no ssn is set' do
        expect(profile.decrypted_ssn(decrypter: user)).to eq nil
      end
    end

    context 'ssn is set' do
      before { profile.update(ssn: '111-11-1111') }

      context 'for an authorized decrypter' do
        it 'returns the decrypted field value if the requester can decrypt it' do
          expect(profile.ssn).to be_a Strongbox::Lock
          expect(profile.decrypted_ssn(decrypter: user)).to eq '111-11-1111'
        end

        it 'logs the decryption request if the requester can decrypt it' do
          expect do
            profile.decrypted_ssn(decrypter: user, reason: 'for create account')
          end.to change(DecryptionLog, :count).by(1)
          log = profile.decryption_logs.last
          expect(log.decrypter).to eq user
          expect(log.source).to eq profile
          expect(log.field).to eq 'ssn'
          expect(log.notes).to eq 'for create account'
          expect(log.result).to eq 'authorized'
        end
      end

      context 'for an unauthorized decrypter' do
        let(:user2) { create(:user) }

        it 'returns nil ' do
          expect(profile.ssn).to be_a Strongbox::Lock
          expect {
            profile.decrypted_ssn(decrypter: user2)
          }.to raise_error UnauthorizedDecryptionAttempt
        end

        it 'logs the decryption unauthorization' do
          expect do
            profile.decrypted_ssn(
              decrypter: user2,
              reason: 'for create account'
            )
          end.to raise_error UnauthorizedDecryptionAttempt
          log = profile.decryption_logs.last
          expect(log.decrypter).to eq user2
          expect(log.source).to eq profile
          expect(log.field).to eq 'ssn'
          expect(log.notes).to eq 'for create account'
          expect(log.result).to eq 'unauthorized'
        end
      end
    end
  end
end
