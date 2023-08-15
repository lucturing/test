require 'rails_helper'

RSpec.describe AccountApplications::Creators::Standard, :include_vault_client do
  let!(:user) { create :user }
  let!(:partner) { create :user }
  let!(:pa1) { create :person_application, bank_client: :fbo, user: user }
  let!(:pa2) { create :person_application, bank_client: :fbo, user: partner }
  let(:team_id) { nil }
  let(:skip_notifications) { false }

  subject do
    described_class.new(
      person_applications: [pa1, pa2],
      team_id: team_id,
      skip_notifications: skip_notifications
    )
  end

  describe '#process' do
    it 'does not create an application if the person apps are not valid' do
      expect(user).to receive(:can_apply_for_account?).and_return false
      expect { subject.process }.to_not change(AccountApplication, :count)
      expect(subject.errors).to eq [{ user: 'is ineligible for new account' }]
    end

    it 'records an error if the account application could not be saved' do
      expect(subject.account_application).to receive(:save)
        .at_least(1)
        .times.and_return false
      expect(subject.account_application).to receive(
        :errors
      ).and_return OpenStruct.new(full_messages: ['hi kevin'])
      expect { subject.process }.to_not change(AccountApplication, :count)
      expect(subject.errors).to eq [
           { account_application: 'could not be saved: hi kevin' }
         ]
    end

    it 'creates an account application with its person applications' do
      expect { subject.process }.to change(AccountApplication, :count).by(1)
      expect(subject.account_application.person_applications).to match_array [
                    pa1,
                    pa2
                  ]
    end

    it 'processes the submitter for tp kyc models' do
      submitter =
        AccountApplications::Submitter.new(
          account_application: subject.account_application
        )
      expect(submitter).to receive(:process).with(async: true)
      expect(AccountApplications::Submitter).to receive(:new).with(
        account_application: subject.account_application
      ).and_return submitter
      subject.process
    end
  end

  describe '#account_application' do
    context 'kyc model' do
      it 'builds an account application with the correct kyc model' do
        sub =
          described_class.new(
            person_applications: [pa1, pa2],
            kyc_model: 'zeta_alloy'
          )
        expect(sub.account_application.kyc_model).to eq 'zeta_alloy'
      end

      it 'builds an account application with the correct kyc model' do
        sub =
          described_class.new(
            person_applications: [pa1, pa2],
            kyc_model: 'tp_alloy'
          )
        expect(sub.account_application.kyc_model).to eq 'tp_alloy'
      end
    end

    context 'for a joint application' do
      it 'builds an account application with the correct attributes' do
        expect(subject.account_application).to have_attributes(
          status: 'pending',
          product: 'personal_checking',
          bank_client: 'fbo',
          skip_notifications: false,
          account_type: 'joint',
          team_id: nil,
          kyc_model: ENV['JOINT_KYC_MODEL']
        )
      end
    end

    context 'for a personal application' do
      subject { described_class.new(person_applications: [pa1]) }

      it 'builds an account application with the correct attributes' do
        expect(subject.account_application).to have_attributes(
          status: 'pending',
          product: 'personal_checking',
          bank_client: 'fbo',
          skip_notifications: false,
          account_type: 'individual',
          team_id: nil,
          kyc_model: ENV['IND_KYC_MODEL']
        )
      end
    end
  end
end
