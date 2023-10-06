require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Cards::SingleUse do
  let(:user_team) { account.team }
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:card) { create(:card, account: account, name: 'Virtual Card 7') }
  let!(:card_event) do
    create(
      :card_event,
      :auth_capture,
      card: card,
      amount_in_cents: -30_00,
      trace_id: '123abc',
      merchant: create(:merchant, name: 'Petes Pickled Peppers')
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: card.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'card_single_use'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Petes Pickled Peppers' }
      let(:body) do
        "Your single use card Virtual Card 7 was terminated.\n(Team #{user_team.name})"
      end
      let(:meta) do
        event.meta.merge(grouping: 'virtual_cards', team_id: user_team.id)
      end
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
