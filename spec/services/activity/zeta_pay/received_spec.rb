require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::ZetaPay::Received do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: original_meta.as_json
    )
  end
  let(:xfer) { create(:transfer, creator: user) }
  let(:tx) { create(:tran, transfer: xfer, amount_in_cents: 998) }
  let(:original_meta) { { team_id: account.team.id, transaction_id: tx.id } }

  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'zeta_pay_received'
    end
  end

  describe '#process' do
    it 'sends an email'

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { "💰 You've got money!" }
      let(:body) do
        "#{user.first_name} sent $9.98 to your personal account using Zeta Pay."
      end

      let(:source) { xfer }
      let(:meta) { event.meta.merge(grouping: 'zetapay') }
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Cha-Ching - you got money! 🤑' }
      let(:body) do
        "#{user.first_name} sent $9.98 to your personal account using Zeta Pay."
      end
      let(:meta) { event.meta.merge(grouping: 'alerts') }
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end
  end
end
