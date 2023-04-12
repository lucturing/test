require 'rails_helper'

RSpec.describe AccountApplications::Submitter, :include_vault_client do
  let!(:user) { create :user }
  let!(:partner) { create :user }
  let!(:pa1) { create :person_application, bank_client: :fbo, user: user }
  let!(:pa2) { create :person_application, bank_client: :fbo, user: partner }
  let(:aa) do
    obj = build(:account_application)
    obj.update(person_applications: [pa1, pa2])
    obj
  end

  subject { described_class.new(account_application: aa) }

  describe '#process' do
    context "for kyc model #{Alloy::Utils::ZETA_MODEL}" do
      before { aa.update(kyc_model: 'zeta_alloy') }
      it 'enqueues the submitter job ' do
        expect(AccountApplications::SubmitterJob).to receive(:perform_later)
          .with(id: aa.id)
        subject.process
      end

      it 'submits the account app immediately if async is false' do
        expect(aa).to receive(:submit)
        subject.process(async: false)
      end
    end

    context "for kyc model #{Alloy::Utils::TP_MODEL}" do
      before { aa.update(kyc_model: 'tp_alloy') }

      it 'submits the account app immediately if async is false' do
        expect(aa).to receive(:submit)
        subject.process(async: false)
      end

      it 'submits the account app immediately if async is true' do
        expect(aa).to receive(:submit)
        subject.process(async: true)
      end
    end
  end
end
