require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::OverdrawnReminder do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'overdrawn_reminder',
      meta: {
        id: account.id,
        balance: -1200
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  before { user.update(pfm_user: create(:pfm_user, first_name: 'Dave')) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::OverdrawnReminder::EVENT
      ).to eq 'overdrawn_reminder'
    end
  end

  describe '#process' do
    before { Timecop.freeze(Date.parse('2021-01-01').beginning_of_day) }
    after { Timecop.return }
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
