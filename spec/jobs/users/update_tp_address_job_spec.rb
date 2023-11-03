require 'rails_helper'

RSpec.describe Users::UpdateTpAddressJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create :user, :with_account }
  let(:profile) { user.profile }
  let(:address_params) { {} }

  before { user.profile.update!(address_params) }

  it 'enqueues the job' do
    expect {
      described_class.perform_later(user_id: user.id)
    }.to have_enqueued_job(described_class).on_queue(:low)
  end

  describe '#perform', :include_vault_client do
    let(:subject) { described_class.new(user_id: user.id) }

    context 'with an fbo account' do
      let(:tp_id) { user.account_ownerships.first.tp_owner_id }

      it 'sends the right data to TP' do
        expect(vault_client.person_api).to receive(:update).with(
          id: tp_id,
          params: {
            email: user.email,
            phone_number: user.phone_number,
            mailing_address: {
              city: nil,
              postal_code: nil,
              state: nil,
              street_line_1: nil,
              street_line_2: nil
            },
            physical_address: {
              city: nil,
              postal_code: nil,
              state: nil,
              street_line_1: nil,
              street_line_2: nil
            }
          }
        )
        expect { subject.perform_now }.to raise_error SafeJobRetryError
      end

      context 'with address info' do
        let!(:address_params) do
          {
            street_address_1: '123 Woof St',
            street_address_2: 'Apt 2',
            city: 'Los Angeles',
            state: 'CA',
            zipcode: '93210',
            mailing_street_address_1: '22 Surf Ave',
            mailing_city: 'Santa Barbara',
            mailing_state: 'CA',
            mailing_zipcode: '93110'
          }
        end

        it 'sends the right data to TP' do
          expect(vault_client.person_api).to receive(:update).with(
            id: tp_id,
            params: {
              email: user.email,
              phone_number: user.phone_number,
              physical_address: {
                city: 'Los Angeles',
                postal_code: '93210',
                state: 'CA',
                street_line_1: '123 Woof St',
                street_line_2: 'Apt 2'
              },
              mailing_address: {
                city: 'Santa Barbara',
                postal_code: '93110',
                state: 'CA',
                street_line_1: '22 Surf Ave',
                street_line_2: nil
              }
            }
          )
          expect { subject.perform_now }.to raise_error SafeJobRetryError
        end
      end

      it 'sends the right data to TP' do
        expect(vault_client.person_api).to receive(:update).with(
          id: tp_id,
          params: {
            email: user.email,
            phone_number: user.phone_number,
            mailing_address: {
              city: nil,
              postal_code: nil,
              state: nil,
              street_line_1: nil,
              street_line_2: nil
            },
            physical_address: {
              city: nil,
              postal_code: nil,
              state: nil,
              street_line_1: nil,
              street_line_2: nil
            }
          }
        )
        expect { subject.perform_now }.to raise_error SafeJobRetryError
      end
    end
  end
end
