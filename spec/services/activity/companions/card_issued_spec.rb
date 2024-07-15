require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Companions::CardIssued do
  let!(:user) { create(:user, :with_partner, :with_account) }
  let(:account) { user.accounts.first }
  let(:partner) { user.partners.first }
  let!(:account_team) do
    account.team.tap { |t| t.update(name: 'Cereal Killers') }
  end
  let(:companion) do
    create(
      :companion,
      first_name: 'Raisin',
      last_name: 'Bran',
      account: account,
      host_user: partner
    )
  end

  let(:event) do
    build :activity_event,
          event: described_class::EVENT,
          user: user,
          meta: {
            companion_id: companion.id,
            account_id: account.id
          }
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'companion_card_issued'
    end
  end

  describe '#process' do
    it 'sends an email' do
      expect(CompanionMailer).to receive(:card_issued)
        .with(user: user, account: account, companion: companion)
        .and_return(double('mail', deliver_later: true))
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Be on the lookout 👀 📫' }
      let(:body) do
        "#{companion.host_user.first_name} Companion card should arrive within the next 7 - 14 business days. Keep an eye out for that white envelope."
      end
      let(:meta) { event.meta.merge(grouping: 'cards') }
      let(:team) { account_team }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
