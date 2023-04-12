require 'rails_helper'

RSpec.describe PersonApplications::Creator, :include_vault_client do
  let!(:bank) { create(:bank) }
  let!(:user) { create :user }

  let(:profile) { user.profile }

  subject { described_class.new(user: user) }

  describe '#process' do
    it 'ensures the legal name is captured on the user profile' do
      expect(profile.legal_first_name).to eq nil
      subject.process
      expect(profile.reload.legal_first_name).to eq user.first_name
    end

    it 'creates the user a new person application' do
      expect { subject.process }.to change(user.person_applications, :count).by(
        1
      )
      expect(subject.person_application.kyc_required).to eq true
      expect(subject.person_application.kyc_status).to eq nil
      expect(subject.person_application.kyced_parent_id).to eq nil
    end

    it 'submits the application to the BaaS' do
      pa = create(:person_application, external_id: nil)
      expect(subject).to receive(:person_application)
        .at_least(1)
        .times.and_return pa
      submitter = PersonApplications::Tp::Submitter.new(person_application: nil)

      expect(submitter).to receive(:process)
      expect(PersonApplications::Tp::Submitter).to receive(:new).with(
        person_application: pa
      ).and_return submitter

      subject.process
    end

    it 'returns false if the submitter has errors' do
      submitter = PersonApplications::Tp::Submitter.new(person_application: nil)
      expect(submitter).to receive(:process)
      expect(submitter).to receive(:success?).and_return false
      expect(submitter).to receive(:errors).and_return({ hi: 'kev' })
      expect(PersonApplications::Tp::Submitter).to receive(
        :new
      ).and_return submitter
      expect(subject.process).to eq false
      expect(subject.errors).to eq({ hi: 'kev' })
    end

    context 'for a user with an existing denied person application' do
      let!(:pa) do
        create(:person_application, user: user, kyc_status: 'denied')
      end

      it 'creates a new person application' do
        expect { subject.process }.to change(user.person_applications, :count)
          .by(1)
        expect(subject.person_application.kyc_required).to eq true
        expect(subject.person_application.kyc_status).to eq nil
        expect(subject.person_application.kyced_parent_id).to eq nil
      end
    end

    context 'for a user with an existing MR person application' do
      let!(:pa) do
        create(:person_application, user: user, kyc_status: 'manual_review')
      end

      it 'creates a new person application' do
        expect { subject.process }.to change(user.person_applications, :count)
          .by(1)
        expect(subject.person_application.kyc_required).to eq true
        expect(subject.person_application.kyc_status).to eq nil
        expect(subject.person_application.kyced_parent_id).to eq nil
      end
    end

    context 'for a user with an existing approved person application' do
      let!(:pa) do
        create(:person_application, user: user, kyc_status: 'approved')
      end

      it 'doesnt create a new person application' do
        expect { subject.process }.to_not change(
                        user.person_applications,
                        :count
                      )
        expect(subject.person_application).to eq pa
      end

      it 'creates a new person application when forced and sets up the KYC status' do
        subject = described_class.new(user: user, force_new_application: true)
        expect { subject.process }.to change(user.person_applications, :count)
          .by(1)
        expect(subject.person_application).to_not eq pa
        expect(subject.person_application.kyc_required).to eq false
        expect(subject.person_application.kyc_status).to eq 'approved'
        expect(subject.person_application.kyced_parent_id).to eq pa.id
      end

      it 'creates a new person application if the existing is invalidated but skips kyc' do
        pa.invalidate
        expect { subject.process }.to change(user.person_applications, :count)
          .by(1)
        expect(subject.person_application.id).to_not eq pa.id
        expect(subject.person_application.kyc_required).to eq false
        expect(subject.person_application.kyc_status).to eq 'approved'
        expect(subject.person_application.kyced_parent_id).to eq pa.id
      end
    end
  end
end
