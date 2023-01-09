require 'rails_helper'

RSpec.describe Users::ProfileUpdater do
  let_it_be(:user) { create :user, :with_partner, :with_account }
  let(:profile) { user.profile }

  subject { described_class.new(user: user, params: params) }

  xdescribe '#process' do
    context 'parameters are valid' do
      let(:params) do
        {
          seen_ftes: ['applesauce'],
          relationship_status: 'dating',
          timezone: 'America/New_York',
          pending_partner_first_name: 'Frank',
          pending_partner_last_name: 'Enbeans',
          pending_partner_date_of_birth: '12/12/1912'
        }
      end

      it 'updates user fields' do
        expect { subject.process }.to(
          change do
              user.reload.values_at(params.except(:relationship_status).keys)
            end
            .from([[], nil, nil, nil, nil])
            .to(
              [
                ['applesauce'],
                'America/New_York',
                'Frank',
                'Enbeans',
                Date.parse('12/12/1912')
              ]
            )
        )
      end

      it 'updates the relationship status' do
        expect { subject.process }.to(
          change { user.relationships.last.reload.status }.to('dating')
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

      describe 'address validations' do
        context 'lob verification fails' do
          before do
            allow_any_instance_of(Address::Domestic).to receive(:valid?) {
              false
            }
          end

          let(:params) do
            {
              street_address_1: '123 A Street',
              street_address_2: 'Apt 2B',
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
                zipcode: '54321'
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

        context 'with an invalid address' do
          let(:params) do
            {
              street_address_1: ' ',
              street_address_2: ' ',
              city: ' ',
              state: 'TY',
              zipcode: '00000'
            }
          end

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 { street_address_1: 'Your residential address is not valid.' }
               ]
          end
        end

        context 'with an invalid mailing address' do
          let(:params) do
            {
              mailing_street_address_1: '123 Somewheresville Ln',
              mailing_street_address_2: nil,
              mailing_city: nil,
              mailing_state: 'AL',
              mailing_zipcode: '43112'
            }
          end

          it 'is false' do
            expect(subject.valid_params?).to be false
          end

          it 'has appropriate error messages' do
            subject.valid_params?
            expect(subject.errors).to eq [
                 { street_address_1: 'Your mailing address is not valid.' }
               ]
          end
        end
      end
    end
  end
end
