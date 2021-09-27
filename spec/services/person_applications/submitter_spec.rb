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
                user_id: user.id,
                ip_address: nil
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
          profile.update!(
            date_of_birth: '1999-12-31',
            ssn: '123456789',
            ssn_token: nil,
            ssn_last_4: nil,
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
                  user_id: user.id,
                  ip_address: nil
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
    pending
  end
end
