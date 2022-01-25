require 'rails_helper'

RSpec.describe PersonApplications::Submitter, :include_vault_client do
  let!(:user) { create :user }
  let!(:pa) do
    create :person_application,
           bank_client: :miser,
           user: user,
           external_id: nil
  end
  let(:profile) { user.profile }

  subject { described_class.new(person_application: pa) }

  describe 'proxy use' do
    context 'with an SSN token on the users profile' do
      before do
        profile.update!(
          date_of_birth: '1999-12-31',
          ssn: nil,
          ssn_token: 'tkn_0hithere123',
          ssn_last_4: '4321',
          city: 'Bozzzeman',
          state: 'Montana',
          street_address_1: 'Meow St',
          zipcode: '10101'
        )
      end

      it 'uses the proxy connection' do
        expect(vault_client.person_application_api).to receive(:create)
          .with(
            params: {
              citizenship: user.profile.citizenship,
              bankdata: {
                ip_address: nil
              },
              date_of_birth: user.profile.date_of_birth,
              email_address: user.email,
              first_name: user.first_name,
              last_name: user.last_name,
              middle_name: nil,
              phone_number: user.phone_number,
              physical_address: {
                street_line_1: profile.street_address_1,
                street_line_2: profile.street_address_2,
                city: profile.city,
                state: profile.state,
                postal_code: profile.zipcode
              },
              tin: user.profile.ssn_token,
              userdata: {
                user_id: user.id
              }
            },
            proxy: true
          )
          .and_return(pa_create_response)

        subject.process
      end

      context 'with an encrypted SSN on the users profile' do
        let!(:system_account) { create(:system_account_admin) }

        before do
          profile.update_columns(ssn_token: nil, ssn_last_4: nil)
          profile.update!(
            date_of_birth: '1999-12-31',
            ssn: '123456789',
            city: 'Bozzzeman',
            state: 'Montana',
            street_address_1: 'Meow St',
            zipcode: '10101'
          )
        end

        it 'uses the regular post connection' do
          expect(vault_client.person_application_api).to receive(:create)
            .with(
              params: {
                citizenship: user.profile.citizenship,
                bankdata: {
                  ip_address: nil
                },
                date_of_birth: user.profile.date_of_birth,
                email_address: user.email,
                first_name: user.first_name,
                last_name: user.last_name,
                middle_name: nil,
                phone_number: user.phone_number,
                physical_address: {
                  street_line_1: profile.street_address_1,
                  street_line_2: profile.street_address_2,
                  city: profile.city,
                  state: profile.state,
                  postal_code: profile.zipcode
                },
                tin: '123456789',
                userdata: {
                  user_id: user.id
                }
              },
              proxy: false
            )
            .and_return(pa_create_response)

          subject.process
        end
      end
    end
  end

  describe '#process' do
    context 'when required fields are missing' do
      before do
        profile.update!(
          date_of_birth: nil,
          ssn: nil,
          ssn_token: 'tkn_0hithere123',
          ssn_last_4: '4321',
          city: 'Bozzzeman',
          state: 'Montana',
          street_address_1: 'Meow St',
          zipcode: '10101'
        )
      end

      it 'does not submit the application' do
        expect { subject.process }.to_not change { PersonApplication.count }
      end

      it 'populates errors' do
        subject.process
        expect(subject.errors).to eq ['date_of_birth must be present']
      end
    end
  end

  context 'when a TP error is encountered' do
    before do
      profile.update!(
        date_of_birth: '2021-01-01',
        ssn: nil,
        ssn_token: 'tkn_0hithere123',
        ssn_last_4: '4321',
        city: 'Bozzzeman',
        state: 'Montana',
        street_address_1: 'Meow St',
        zipcode: '10101'
      )
    end

    before do
      expect(vault_client.person_application_api).to receive(:create)
        .and_return(
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(
            status: 500,
            body: { errors: 'who can say really' }.to_json
          )
        )
      )
    end

    it 'populates errors' do
      expect { subject.process }.to raise_error(
        Treasury::Errors::PersonApplicationError,
        { errors: 'who can say really' }.to_s
      )
      expect(ErrorLog.last).to have_attributes(
        data: ['Received Treasury error: {"errors":"who can say really"}'],
        location: "#{described_class}#process",
        message:
          "Encountered errors while submitting PersonApplication for User ##{user.id}"
      )
    end
  end
end
