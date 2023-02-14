require 'rails_helper'

RSpec.describe AccountApplications::Submitter, :include_vault_client do
  let!(:user) { create :user }
  let!(:partner) { create :user }
  let!(:pa1) { create :person_application, bank_client: :fbo, user: user }
  let!(:pa2) { create :person_application, bank_client: :fbo, user: partner }
  let(:team_id) { nil }
  let(:skip_notifications) { false }

  subject do
    described_class.new(
      user_application: pa1,
      partner_application: pa2,
      team_id: team_id,
      skip_notifications: skip_notifications
    )
  end

  describe 'processing' do
    context 'account application submitted & approved' do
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

      context 'team ID present & and notifications skipped' do
        let(:team_id) { create(:team).id }
        let(:skip_notifications) { true }

        it 'sets these attributes on the new account_application' do
          subject.process
          expect(subject.account_application).to have_attributes(
            team_id: team_id,
            skip_notifications: true
          )
        end
      end
    end

    context 'account application submitted & rejected' do
      let(:tp_apply_status) { Treasury::Utils::REJECTED_STATUS }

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
      let(:tp_apply_status) { Treasury::Utils::MANUAL_REVIEW }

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

    context 'disallowed users' do
      before { partner.update(kyc_application_denied_at: Time.current) }

      it 'process returns false' do
        expect(subject.process).to be false
      end

      it 'is not valid?' do
        subject.process
        expect(subject).to_not be_valid
      end

      it 'has the correct errors' do
        subject.process
        expect(subject.errors).to eq [{ user: 'is ineligible for new account' }]
      end
    end

    context 'TP error' do
      let(:apply_create_response) do
        Vault::Responses::Generic.new(
          OpenStruct.new({ status: 500, body: { oh: :no }.to_json })
        )
      end
      it 'process returns false' do
        expect(subject.process).to be false
      end

      it 'is not valid?' do
        subject.process
        expect(subject).to_not be_valid
      end

      it 'is not successful' do
        subject.process
        expect(subject.success?).to be false
      end

      it 'has the right status' do
        subject.process
        expect(subject.status).to eq 'pending'
      end

      it 'has the correct errors' do
        subject.process
        expect(subject.errors).to eq [
             {
               account_application:
                 "AccountApplication #{
                   AccountApplication.last.id
                 } could not be created via API: Received status 500, body {:oh=>\"no\"}"
             }
           ]
      end
    end
  end
end
