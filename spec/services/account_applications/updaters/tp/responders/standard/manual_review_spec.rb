require 'rails_helper'

RSpec.describe AccountApplications::Updaters::Tp::Responders::Standard::ManualReview,
               :include_vault_client do
  let(:aa) { create(:account_application, :individual, tp_id: 'tp123') }
  let(:pa) { aa.person_applications.last }
  let(:data) { OpenStruct.new(account_id: 'acc_123', status: 'manual_review') }
  let(:subject) { described_class.new(account_application: aa, data: data) }

  describe '#process' do
    it 'updates the account application data' do
      subject.process
      expect(subject.account_application.status).to eq 'manual_review'
      expect(subject.account_application.original_status).to eq 'manual_review'
    end

    it 'triggers the KYC job' do
      expect(PersonApplications::KycJob).to receive(:perform_later).with(
        id: pa.id
      )
      subject.process
    end
  end
end
