require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::BillInfoTransferCreated do
  let(:user_team) { create(:team) }
  let(:account) { create(:account) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let!(:bill_info) do
    account.bill_info.update!(
      data: [{ amountInCents: 100_000 }].as_json,
      shared_split_data: [
        { percentage: 50, userId: user.id.to_s },
        { percentage: 50, userId: partner.id.to_s }
      ].as_json
    )
  end
  let(:event) do
    ActivityEvent.new(user: user, event: 'bill_info_transfer_created')
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'bill_info_transfer_created'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Account funded 💰.' }
      let(:body) do
        "Hey, #{
          partner.first_name
        } used Zeta to help you both figure out how much to deposit each month. Your monthly contribution is $500.00."
      end
      let(:expires_at) { 10.days.from_now }
      let(:meta) { event.meta.merge(grouping: 'bill_reserve') }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Account funded 💰.' }
      let(:body) { "Now it's your turn. Tap to set up your contribution." }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'bill_reserve',
          team_id: user_team.id
        )
      end
      let(:no_rollup) { true }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
