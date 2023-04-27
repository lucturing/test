require 'rails_helper'

RSpec.describe AccountApplications::Submitters::Tp::V2, :include_vault_client do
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
    context 'for a joint account' do
      context 'when no person apps have been kycd yet' do
        it 'stops KYC when the first one is declined and calls the decisioner' do
          r = PersonApplications::KycRunner.new(person_application: pa1)
          pa1.kyc_status = PersonApplication::DENIED_STATUS
          expect(r).to receive(:process).and_return(pa1)
          expect(PersonApplications::KycRunner).to receive(:new).with(
            person_application: pa1
          ).and_return r
          expect_any_instance_of(AccountApplications::Decisioner).to receive(
            :process
          )
          subject.process
        end

        it 'continues KYC when one doesnt deny' do
          allow_any_instance_of(
            PersonApplications::Kyc::ZetaAlloy::Creator
          ).to receive(:process)
          expect(PersonApplications::KycRunner).to receive(:new)
            .exactly(2)
            .times
            .and_call_original
          expect_any_instance_of(AccountApplications::Decisioner).to receive(
            :process
          )
          subject.process
        end
      end
    end
  end
end
