require 'rails_helper'

RSpec.describe Affirm::Status, :include_vault_client do
  let!(:user) { create :user, :with_partner, :with_account, :with_profile }
  let(:account) { user.accounts.first }
  let(:opt_in_record) do
    create :data_sharing_opt_in, user: user, partner: 'affirm'
  end

  subject { described_class.new(user: user) }

  describe '#refresh' do
    it 'queries the users status from Affirm' do
      expect(vault_client.affirm_user_api).to(
        receive(:get_status).with(user: user)
      )
      subject.refresh
    end

    it 'updates the records last updated timestamp' do
      expect { subject.refresh }.to(
        change { opt_in_record.reload.last_update_at }
          .from(nil)
          .to(a_kind_of(Time))
      )
    end

    it 'records the latest integration metadata' do
      expect { subject.refresh }.to(
        change { opt_in_record.reload.integration_metadata }
          .from({})
          .to(affirm_get_status_response.data.to_h.deep_stringify_keys)
      )
    end

    context 'on failure' do
      let(:affirm_get_status_response) do
        Vault::Responses::Generic.new(
          OpenStruct.new(status: 500, body: { error: 'something exploded' })
        )
      end

      it 'logs the error' do
        expect { subject.refresh }.to change { ErrorLog.count }.by(1)
      end

      it 'does not update the timestamp or metadata' do
        expect { subject.refresh }.to_not(
          change { opt_in_record.reload.attributes }
        )
      end
    end
  end

  describe '#needs_opt_in?' do
    it 'returns true by default' do
      expect(subject.needs_opt_in?).to eq true
    end

    describe 'when user has already opted-in' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               opted_in_at: Time.current,
               user: user,
               partner: 'affirm'
      end

      it 'returns false' do
        expect(subject.needs_opt_in?).to eq false
      end
    end

    describe 'when user has already opted-out' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               opted_out_at: Time.current,
               user: user,
               partner: 'affirm'
      end

      it 'returns false' do
        expect(subject.needs_opt_in?).to eq false
      end
    end
  end

  describe '#needs_refresh?' do
    describe 'when user has opted out' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               opted_out_at: Time.current,
               user: user,
               partner: 'affirm'
      end

      it 'returns false' do
        expect(subject.needs_refresh?).to eq false
      end
    end

    describe 'when user has not yet opted in' do
      it 'returns false' do
        expect(subject.needs_refresh?).to eq false
      end
    end

    context 'data was synced recently' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               user: user,
               partner: 'affirm',
               opted_in_at: 1.day.ago,
               last_update_at: 2.minutes.ago
      end

      it 'returns false' do
        expect(subject.needs_refresh?).to eq false
      end
    end

    context 'data was not synced recently' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               user: user,
               partner: 'affirm',
               opted_in_at: 1.day.ago,
               last_update_at: 1.day.ago
      end

      it 'returns true' do
        expect(subject.needs_refresh?).to eq true
      end
    end
  end
end
