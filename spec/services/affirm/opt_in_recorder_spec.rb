require 'rails_helper'

RSpec.describe Affirm::OptInRecorder, :include_vault_client do
  let!(:user) { create :user, :with_partner, :with_account, :with_profile }
  let(:account) { user.accounts.first }
  let(:opt_in_record) do
    create :data_sharing_opt_in, user: user, partner: 'affirm'
  end

  subject { described_class.new(user: user) }

  describe '#process' do
    context 'user has not yet opted-in' do
      it 'makes the correct API call to share data w/Affirm' do
        expect(vault_client.affirm_user_api).to receive(:create).with(
          user: user
        )
        subject.process
      end

      it 'updates the opt-in record' do
        expect { subject.process }.to(
          change do
              subject.opt_in_record.values_at(
                :opted_in_at,
                :integration_metadata
              )
            end
            .from([nil, {}])
            .to(
              [
                a_kind_of(Time),
                { 'account_creation_url' => 'http://open.account.plz' }
              ]
            )
        )
      end

      it 'has no errors' do
        subject.process
        expect(subject.errors).to be_empty
      end

      context 'account creation URL is missing' do
        let(:affirm_create_response) do
          build :api_response, body: { payload: 'has changed' }
        end

        it 'makes an error log' do
          expect { subject.process }.to change { ErrorLog.count }.by(1)
        end
      end

      context 'api failure' do
        let(:affirm_create_response) do
          build :api_response, status: 500, body: { error: 'oh no' }
        end

        it 'does not record opt-in' do
          expect { subject.process }.to_not(
            change do
              subject.opt_in_record.values_at(
                :opted_in_at,
                :integration_metadata
              )
            end
          )
        end

        it 'returns false and populates errors' do
          subject.process
          expect(subject.errors).to contain_exactly(
            'Recieved an error while trying to share data with Affirm'
          )
        end

        it 'makes an error log' do
          expect { subject.process }.to change { ErrorLog.count }.by(1)
        end
      end
    end

    context 'user is already opted-in' do
      let!(:opt_in) do
        create :data_sharing_opt_in,
               user: user,
               partner: 'affirm',
               opted_in_at: Time.current
      end

      it 'returns true with no errors' do
        expect(subject.process).to be true
        expect(subject.errors).to be_empty
      end

      it 'does not re-record opt-in' do
        expect { subject.process }.to_not(
          change do
            subject.opt_in_record.values_at(:opted_in_at, :integration_metadata)
          end
        )
      end
    end

    context 'user is disqualified' do
      let!(:opt_in) do
        create :data_sharing_opt_in,
               user: user,
               partner: 'affirm',
               state: Affirm::Status::DISQUALIFIED,
               opted_in_at: Time.current
      end

      it 'returns false with errors' do
        expect(subject.process).to be false
        expect(subject.errors).to contain_exactly(
          'User has already shared data with Affirm'
        )
      end

      it 'makes an error log' do
        expect { subject.process }.to change { ErrorLog.count }.by(1)
      end

      it 'does not re-record opt-in' do
        expect { subject.process }.to_not(
          change do
            subject.opt_in_record.values_at(:opted_in_at, :integration_metadata)
          end
        )
      end
    end
  end
end
