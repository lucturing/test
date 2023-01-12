require 'rails_helper'

RSpec.describe Users::ProfileUpdater do
  let_it_be(:user) { create :user, :with_partner, :with_account }
  let(:profile) { user.profile }

  subject { described_class.new(user: user, params: params) }

  describe '#process' do
    context 'parameters are valid' do
      let(:address1) { build :address }
      let(:address2) { build :address }
      let(:params) do
        {
          skip_address_verify: true,
          street_address_1: address1.street_line_1,
          street_address_2: address1.street_line_2,
          city: address1.city,
          state: address1.state,
          zipcode: address1.postal_code,
          mailing_street_address_1: address2.street_line_1,
          mailing_street_address_2: address2.street_line_2,
          mailing_city: address2.city,
          mailing_state: address2.state,
          mailing_zipcode: address2.postal_code,
          ssn_last_4: '1234',
          ssn_token: 'tkn_12345678',
          anniversary: '1999-12-31',
          date_of_birth: '1975-12-12',
          legal_first_name: 'Meepenmorper',
          dec_2021_attestation_at: Time.current,
          rdc_jan_2022_attestation_at: Time.current,
          june_2022_attested_at: Time.current
        }
      end

      it 'updates user fields' do
        expect { subject.process }.to(
          change do
            profile.reload.slice(params.except(:skip_address_verify).keys)
          end.to(
            {
              'street_address_1' => address1.street_line_1,
              'street_address_2' => address1.street_line_2,
              'city' => address1.city,
              'state' => address1.state,
              'zipcode' => address1.postal_code,
              'mailing_street_address_1' => address2.street_line_1,
              'mailing_street_address_2' => address2.street_line_2,
              'mailing_city' => address2.city,
              'mailing_state' => address2.state,
              'mailing_zipcode' => address2.postal_code,
              'ssn_last_4' => '1234',
              'ssn_token' => 'tkn_12345678',
              'anniversary' => Date.parse('1999-12-31'),
              'date_of_birth' => Date.parse('1975-12-12'),
              'legal_first_name' => 'Meepenmorper',
              'dec_2021_attestation_at' => a_kind_of(Time),
              'rdc_jan_2022_attestation_at' => a_kind_of(Time),
              'june_2022_attested_at' => a_kind_of(Time)
            }
          )
        )
      end
    end

    context 'with an invalid timezone' do
      let(:params) { { timezone: 'Venus' } }

      it 'does not update the users timezone' do
        expect { subject.process }.to_not change { user.reload.timezone }
      end
    end
  end

  describe '#valid_params?' do
    context 'parameters are valid' do
      let(:address1) { build :address }
      let(:address2) { build :address }
      let(:params) do
        {
          skip_address_verify: true,
          street_address_1: address1.street_line_1,
          street_address_2: address1.street_line_2,
          city: address1.city,
          state: address1.state,
          zipcode: address1.postal_code,
          mailing_street_address_1: address2.street_line_1,
          mailing_street_address_2: address2.street_line_2,
          mailing_city: address2.city,
          mailing_state: address2.state,
          mailing_zipcode: address2.postal_code,
          ssn_last_4: '1234',
          ssn_token: 'tkn_12345678'
        }
      end

      it 'is true' do
        expect(subject.valid_params?).to be true
      end

      describe 'with an invalid date of birth' do
        context 'malformed' do
          let(:params) { { date_of_birth: '1/40/1990' } }

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 { date_of_birth: 'Your date of birth must be a valid date.' }
               ]
          end
        end
        context 'too young' do
          let(:params) { { date_of_birth: 17.years.ago.iso8601 } }

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 {
                   date_of_birth:
                     'You need to be 18 years or older to open an account.'
                 }
               ]
          end
        end
        context 'too old' do
          let(:params) { { date_of_birth: 200.years.ago.iso8601 } }

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 {
                   date_of_birth:
                     'Did you know? The oldest known person on record lived 122 years.'
                 }
               ]
          end
        end
        context 'in the future' do
          let(:params) { { date_of_birth: 1.day.from_now.iso8601 } }

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 {
                   date_of_birth:
                     "Your birth date cannot be in the future (we don't yet support time travelers)."
                 }
               ]
          end
        end
      end

      describe 'with an invalid anniversary' do
        let(:params) { { anniversary: '1/40/1990' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq [
               { anniversary: 'Your anniversary must be a valid date.' }
             ]
        end
      end

      describe 'with invalid legal_first_name' do
        let(:params) do
          { legal_first_name: '!@#$%^&*()oooooOOOOOooooOOO---1234512345' }
        end

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq [
               {
                 legal_first_name:
                   'Sorry, your legal first name can only contain letters, apostrophes or dashes and cannot be longer than 35 characters.'
               }
             ]
        end
      end

      describe 'address validations' do
        context 'lob verification fails' do
          before do
            allow_any_instance_of(Address::Domestic).to receive(:valid?) {
              false
            }
          end

          let(:params) do
            {
              street_address_1: '123 36-12 St.',
              street_address_2: 'Apt #2B',
              city: 'Allenwrenchtown',
              state: 'WA',
              zipcode: '54321'
            }
          end

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 {
                   street_address_1:
                     'Your residential address could not be verified.'
                 }
               ]
          end

          context 'lob verification succeeds' do
            before do
              allow_any_instance_of(Address::Domestic).to receive(:valid?) {
                true
              }
            end

            let(:params) do
              {
                street_address_1: '123 A Street',
                street_address_2: 'Apt 2B',
                city: 'Allenwrenchtown',
                state: 'WA',
                zipcode: '54321-1234'
              }
            end

            it 'is true' do
              expect(subject.valid_params?).to be true
            end

            it 'has no error messages' do
              subject.valid_params?
              expect(subject.errors).to eq []
            end
          end
        end

        context 'with an invalidly-formatted address' do
          let(:params) do
            {
              street_address_1: '123 Streety McStreets-A-Lot-erson Culvert',
              street_address_2: '@_@',
              city: 'Smeep',
              state: '',
              zipcode: '1234'
            }
          end

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 {
                   street_address_1:
                     'Your street address cannot be longer than 35 characters.'
                 },
                 {
                   street_address_2:
                     'Your street address contains unpermitted characters.'
                 },
                 { state: 'Your state abbreviation cannot be blank.' },
                 { zipcode: 'Your zip code has an invalid format.' }
               ]
          end
        end

        context 'with an invalidly-formatted mailing address' do
          let(:params) do
            {
              mailing_street_address_1: '',
              mailing_street_address_2: 'N/A',
              mailing_city: '!$!$!$!$!$!$$!$!$!$!$!$!$!$$!$!$!$!$$!$!$!$!$!',
              mailing_state: 'N/A',
              mailing_zipcode: '1111111111'
            }
          end

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 {
                   mailing_street_address_1:
                     'Your mailing street address cannot be blank.'
                 },
                 {
                   mailing_street_address_2:
                     'Your mailing street address contains unpermitted characters.'
                 },
                 {
                   mailing_city:
                     'Your mailing city name contains unpermitted characters and must be 18 characters or less. Please use the shortened version.'
                 },
                 {
                   mailing_state:
                     'Your mailing state abbreviation has an invalid format.'
                 },
                 {
                   mailing_zipcode:
                     'Your mailing zip code has an invalid format.'
                 }
               ]
          end
        end
      end
    end
  end
end
