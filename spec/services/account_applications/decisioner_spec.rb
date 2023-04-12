require 'rails_helper'

RSpec.describe AccountApplications::Decisioner, :include_vault_client do
  let(:account_application) { create :account_application, :individual }
  let(:pa) { account_application.person_applications.first }
  let(:subject) do
    described_class.new(account_application: account_application)
  end

  describe '#decision' do
    context 'for an individual app' do
      it 'returns nil if there is no decision' do
        pa.update(kyc_status: nil)
        expect(subject.decision).to eq nil
      end

      it 'returns approved if valid' do
        pa.update(kyc_status: 'approved')
        expect(subject.decision).to eq 'approved'
      end

      it 'returns rejected if valid' do
        pa.update(kyc_status: 'denied')
        expect(subject.decision).to eq 'rejected'
      end

      it 'returns manual_review if valid' do
        pa.update(kyc_status: 'manual_review')
        expect(subject.decision).to eq 'manual_review'
      end
    end

    context 'for an joint app' do
      let(:pa2) { create(:person_application) }

      before do
        account_application.person_applications << pa2
        account_application.save
      end

      it 'returns nil if there is no decision' do
        pa.update(kyc_status: nil)
        pa2.update(kyc_status: nil)
        expect(subject.decision).to eq nil
      end

      it 'returns approved if all valid' do
        pa.update(kyc_status: 'approved')
        pa2.update(kyc_status: 'approved')
        expect(subject.decision).to eq 'approved'
      end

      it 'returns rejected if valid' do
        pa.update(kyc_status: 'denied')
        pa2.update(kyc_status: 'denied')
        expect(subject.decision).to eq 'rejected'
      end

      it 'returns manual_review if valid' do
        pa.update(kyc_status: 'manual_review')
        pa2.update(kyc_status: 'manual_review')
        expect(subject.decision).to eq 'manual_review'
      end

      it 'returns manual_review if only one is MR' do
        pa.update(kyc_status: 'approved')
        pa2.update(kyc_status: 'manual_review')
        expect(subject.decision).to eq 'manual_review'
      end

      it 'returns rejected if only one is denied and one approved' do
        pa.update(kyc_status: 'approved')
        pa2.update(kyc_status: 'denied')
        expect(subject.decision).to eq 'rejected'
      end

      it 'returns rejected if only one is denied and one MR' do
        pa.update(kyc_status: 'manual_review')
        pa2.update(kyc_status: 'denied')
        expect(subject.decision).to eq 'rejected'
      end
    end
  end

  describe '#process' do
    it 'does nothing if there isnt a valid decision' do
      expect(subject).to receive(:decision).and_return(nil)
      expect(subject.account_application).to_not receive(:vault_client)
      subject.process
    end

    context 'for a decline do' do
      before do
        account_application.person_applications.first.update(
          kyc_status: 'denied'
        )
      end

      it 'updates the account application status' do
        expect(account_application.status).to eq 'pending'
        subject.process
        expect(account_application.reload.status).to eq 'rejected'
      end
    end

    context 'for a manual review do' do
      before do
        account_application.person_applications.first.update(
          kyc_status: 'manual_review'
        )
      end

      it 'updates the account application status' do
        expect(account_application.status).to eq 'pending'
        subject.process
        expect(account_application.reload.status).to eq 'manual_review'
      end
    end

    context 'for an approval' do
      before do
        account_application.person_applications.first.update(
          kyc_status: 'approved'
        )
      end

      it 'updates the account application status and submits the account application' do
        expect(account_application.status).to eq 'pending'
        expect(subject.account_application.vault_client.apply_api).to receive(
            :create
          )
          .with(
            idempotency_key: account_application.idempotency_key,
            params: {
              primary_person_application_id:
                account_application.person_applications.first.external_id,
              product: account_application.product,
              person_applications: [
                {
                  id: account_application.person_applications.first.external_id,
                  roles: %w[owner signer]
                }
              ],
              account_product_id: ENV['TP_KYC_EXEMPT_ID']
            }
          )
          .and_return(
            OpenStruct.new(
              'success?' => true,
              :status => 'ok',
              :data => OpenStruct.new(id: 'aa_123')
            )
          )
        expect(AccountApplications::UpdaterJob).to receive(:perform_later).with(
          id: account_application.id
        )
        subject.process
        expect(account_application.reload.status).to eq 'approved'
      end
    end
  end
end
