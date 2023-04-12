require 'rails_helper'

RSpec.describe AccountApplications::Submitters::Tp::V1, :include_vault_client do
  let!(:user) { create :user }
  let!(:partner) { create :user }
  let!(:pa1) do
    create :person_application,
           bank_client: :fbo,
           user: user,
           external_id: 'pa1'
  end
  let!(:pa2) do
    create :person_application,
           bank_client: :fbo,
           user: partner,
           external_id: 'pa2'
  end
  let(:aa) do
    obj = create(:account_application)
    obj.update(person_applications: [pa1, pa2])
    obj
  end

  subject { described_class.new(account_application: aa) }

  describe '#process' do
    context 'for an individual application' do
      let(:aa) do
        obj = create(:account_application)
        obj.update(person_applications: [pa1])
        obj
      end

      context 'that has not been kycd' do
        it 'submits the account application with the expected params' do
          expect(ENV).to receive(:fetch)
            .with('KYC_INDIVIDUAL_ACCOUNT_PRODUCT_ID')
            .and_return('my id')
          expect(aa.vault_client.apply_api).to receive(:create).with(
            idempotency_key: aa.idempotency_key,
            params: {
              primary_person_application_id: 'pa1',
              product: 'personal_checking',
              person_applications: [{ id: 'pa1', roles: %w[owner signer] }],
              account_product_id: 'my id'
            }
          )
          subject.process
        end
      end

      context 'that has been kycd' do
        it 'submits the account application with the expected params' do
          pa1.update(kyc_required: false)
          expect(ENV).to receive(:fetch)
            .with('KYC_EXEMPT_ACCOUNT_PRODUCT_ID')
            .and_return('my id')
          expect(aa.vault_client.apply_api).to receive(:create).with(
            idempotency_key: aa.idempotency_key,
            params: {
              primary_person_application_id: 'pa1',
              product: 'personal_checking',
              person_applications: [{ id: 'pa1', roles: %w[owner signer] }],
              account_product_id: 'my id'
            }
          )
          subject.process
        end
      end
    end

    context 'for a joint application' do
      it 'submits the account application with the expected params' do
        expect(aa.vault_client.apply_api).to receive(:create).with(
          idempotency_key: aa.idempotency_key,
          params: {
            primary_person_application_id: 'pa1',
            product: 'personal_checking',
            person_applications: [
              { id: 'pa1', roles: %w[owner signer] },
              { id: 'pa2', roles: %w[owner signer] }
            ]
          }
        )
        subject.process
      end

      it 'handles a success response' do
        expect(aa.vault_client.apply_api).to receive(:create).and_return(
          OpenStruct.new(
            'success?' => true,
            :status => 'ok',
            :data => OpenStruct.new(id: 'aa_123', status: 'submitted')
          )
        )
        expect(aa.status).to eq 'pending'
        expect(aa.tp_id).to eq nil
        expect(AccountApplications::UpdaterJob).to receive(:perform_later).with(
          id: aa.id
        )
        subject.process
        expect(aa.status).to eq 'submitted'
        expect(aa.tp_id).to eq 'aa_123'
      end
    end
  end
end
