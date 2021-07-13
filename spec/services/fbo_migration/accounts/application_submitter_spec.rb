require 'rails_helper'

RSpec.describe FboMigration::Accounts::ApplicationSubmitter do
  let!(:user) { create :user }
  let!(:partner) { create :user }
  let!(:pa1) { create :person_application, bank_client: :fbo, user: user }
  let!(:pa2) { create :person_application, bank_client: :fbo, user: partner }
  let(:fbo_client) do
    instance_double(
      'Vault::Client',
      apply_api:
        instance_double('Vault::Interfaces::Treasury::Apply', create: resp)
    )
  end
  let(:apply_response) do
    lambda do |success: true, status: Treasury::Utils::APPROVED_STATUS|
      double(
        :apply_response,
        success?: success,
        status: 200,
        data:
          double(
            :data,
            id: 'tp-account-app-id',
            status: status,
            account_id: 'tp-account-id',
            bankdata: { 'kyc_person_status' => status }
          )
      )
    end
  end

  subject { described_class.new(user_pa: pa1, partner_pa: pa2) }

  before do
    allow(Vault::Client).to receive(:new).with(
      context: Vault::Client::TP_FBO_KEY
    ).and_return(fbo_client)
  end

  describe 'processing' do
    context 'account application submitted & approved' do
      let(:resp) { apply_response[] }
      it 'process returns true' do
        expect(subject.process).to be true
      end

      it 'is valid?' do
        subject.process
        expect(subject).to be_valid
      end

      it 'is successful' do
        subject.process
        expect(subject).to be_success
      end

      it 'has the right status' do
        subject.process
        expect(subject.status).to eq Treasury::Utils::APPROVED_STATUS
      end
    end

    context 'account application submitted & rejected' do
      let(:resp) { apply_response[status: Treasury::Utils::REJECTED_STATUS] }

      it 'returns true' do
        expect(subject.process).to be true
      end

      it 'is valid?' do
        subject.process
        expect(subject).to be_valid
      end

      it 'is successful' do
        subject.process
        expect(subject).to be_success
      end

      it 'has the right status' do
        subject.process
        expect(subject.status).to eq Treasury::Utils::REJECTED_STATUS
      end
    end

    context 'account application submitted & manual review' do
      let(:resp) { apply_response[status: Treasury::Utils::MANUAL_REVIEW] }

      it 'returns true' do
        expect(subject.process).to be true
      end

      it 'is valid?' do
        subject.process
        expect(subject).to be_valid
      end

      it 'is successful' do
        subject.process
        expect(subject).to be_success
      end

      it 'has the right status' do
        subject.process
        expect(subject.status).to eq Treasury::Utils::MANUAL_REVIEW
      end
    end
  end
end
