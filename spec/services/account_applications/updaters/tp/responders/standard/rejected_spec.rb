require 'rails_helper'

RSpec.describe AccountApplications::Updaters::Tp::Responders::Standard::Rejected do
  let(:aa) { create(:account_application, :individual, tp_id: 'tp123') }
  let(:pa) { aa.person_applications.last }
  let(:data) { OpenStruct.new(account_id: 'acc_123', status: 'rejected') }
  let(:subject) { described_class.new(account_application: aa, data: data) }

  describe '#process' do
    it 'updates the account application data' do
      subject.process
      expect(subject.account_application.status).to eq 'rejected'
      expect(subject.account_application.original_status).to eq 'rejected'
      expect(subject.account_application.final_decisioned_at).to_not eq nil
    end

    it 'notifies the users' do
      expect(ActivityEvent).to receive(:create)
        .with(
          event: Activity::Accounts::Denied::EVENT,
          user: pa.user,
          meta: {
            id: aa.id
          }
        )
        .and_call_original
      subject.process
    end
  end
end
