# == Schema Information
#
# Table name: profiles
#
#  id                       :bigint           not null, primary key
#  anniversary              :date
#  citizenship              :string
#  city                     :string
#  date_of_birth            :date
#  individual_annual_income :string
#  legal_first_name         :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  occupation               :string
#  pay_frequency            :string
#  source_of_income         :string
#  ssn                      :binary
#  ssn_iv                   :binary
#  ssn_key                  :binary
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  user_id                  :integer          not null
#
# Indexes
#
#  index_profiles_on_user_id  (user_id) UNIQUE
#

require 'rails_helper'

RSpec.describe Profile, type: :model do
  let!(:user) { create(:user, profile: build(:profile)) }
  let!(:profile) { user.profile }

  it { should validate_presence_of(:user_id) }

  describe '#decrypted_ssn' do
    context 'no ssn is set' do
      it 'returns nil if no ssn is set' do
        expect(profile.decrypted_ssn(decrypter: user)).to eq nil
      end
    end

    context 'ssn is set' do
      before do
        profile.update(ssn: '111-11-1111')
      end

      context 'for an authorized decrypter' do
        it 'returns the decrypted field value if the requester can decrypt it' do
          expect(profile.ssn).to be_a Strongbox::Lock
          expect(profile.decrypted_ssn(decrypter: user)).to eq '111-11-1111'
        end

        it 'logs the decryption request if the requester can decrypt it' do
          expect do
            profile.decrypted_ssn(
              decrypter: user,
              reason: 'for create account'
            )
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
          expect{ profile.decrypted_ssn(decrypter: user2) }.to raise_error UnauthorizedDecryptionAttempt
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
