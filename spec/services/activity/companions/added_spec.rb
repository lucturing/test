require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Companions::Added do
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
      expect(described_class::EVENT).to eq 'companion_added'
    end
  end

  describe '#process' do
    it 'sends an email' do
      expect(CompanionMailer).to receive(:companion_added)
        .with(user: user, account_id: account.id, companion: companion)
        .and_return(double('mail', deliver_later: true))
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '🚀 Raisin Bran was added to Cereal Killers' }
      let(:body) do
        "#{partner.first_name} added a new companion card to the account."
      end
      let(:meta) { event.meta }
      let(:team) { account_team }
    end

    describe 'when the user is the host user' do
      let(:event) do
        build(
          :activity_event,
          event: described_class::EVENT,
          user: partner,
          processed_at: Time.current,
          meta: {
            companion_id: companion.id,
            account_id: account.id
          }
        )
      end

      it 'does not create an alert ' do
        expect { subject.process }.to_not(change { Alert.count })
      end

      it 'does send an email' do
        expect(CompanionMailer).to receive(:companion_added)
          .with(user: partner, account_id: account.id, companion: companion)
          .and_return(double('mail', deliver_later: true))
        subject.process
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
