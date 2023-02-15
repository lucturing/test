require 'rails_helper'

RSpec.describe Users::OpenIndividualAccount, :include_vault_client do
  let!(:user) { create :user, :with_profile }
  let!(:default_bank) { create :bank }
  subject { described_class.new(user: user) }

  describe '#process' do
    context 'user has no person application yet' do
      it 'creates a new person app and submits it' do
        expect { subject.process }.to(
          change { user.person_applications.count }.by(1)
        )
      end

      it 'uses the correct product ID' do
        expect(vault_client.apply_api).to receive(:create)
          .with(
            idempotency_key: a_kind_of(String),
            params: {
              primary_person_application_id: a_kind_of(String),
              product: AccountApplication::PRODUCT,
              person_applications: [
                { id: a_kind_of(String), roles: %w[owner signer] }
              ],
              account_product_id: ENV['KYC_INDIVIDUAL_ACCOUNT_PRODUCT_ID']
            }
          ) { apply_create_response }

        subject.process
      end

      it 'creates a new account app and submits it' do
        expect { subject.process }.to(
          change { user.account_applications.count }.by(1)
        )
      end

      it 'returns the account application' do
        expect(subject.process).to be_kind_of(AccountApplication)
      end
    end

    context 'user has a person app from after last address change' do
      let!(:account) { create :account, owners: [user] }
      let!(:existing_pa) { user.person_applications.first }
      let!(:approval_data) do
        create :kyc_datum, :approved, person_application: existing_pa
      end

      before { user.profile.update!(address_updated_at: 2.months.ago) }

      it 'uses the existing person app and submits it' do
        expect(vault_client.apply_api).to receive(:create)
          .with(
            idempotency_key: a_kind_of(String),
            params: {
              primary_person_application_id: existing_pa.external_id,
              product: AccountApplication::PRODUCT,
              person_applications: [
                { id: existing_pa.external_id, roles: %w[owner signer] }
              ],
              account_product_id: ENV['KYC_EXEMPT_ACCOUNT_PRODUCT_ID']
            }
          ) { apply_create_response }

        subject.process
      end

      it 'creates a new account app and submits it' do
        expect { subject.process }.to(
          change { user.account_applications.count }.by(1)
        )
      end

      it 'returns the account application' do
        expect(subject.process).to be_kind_of(AccountApplication)
      end
    end

    context 'user has a person app from before last address change' do
      let!(:account) { create :account, owners: [user] }
      let!(:existing_pa) { user.person_applications.first }

      before { user.profile.update!(address_updated_at: 1.minute.from_now) }

      it 'creates a new person app and submits it' do
        expect { subject.process }.to(
          change { user.person_applications.count }.by(1)
        )
      end

      it 'creates a new account app and submits it' do
        expect { subject.process }.to(
          change { user.account_applications.count }.by(1)
        )
      end

      it 'returns the account application' do
        expect(subject.process).to be_kind_of(AccountApplication)
      end
    end
  end
end
