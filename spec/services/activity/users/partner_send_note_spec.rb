require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Users::PartnerSendNote do
  let!(:user) { create(:user, :with_partner) }
  let!(:account) do
    create(:account, owners: [user, user.partner], team: create(:team))
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'partner_sendnote',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'partner_sendnote'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { "Tell #{user.partner.first_name} you're here" }
      let(:body) do
        "Team work makes the dream work. Zeta makes it easy to send #{
          user.partner.first_name
        } a note."
      end
      let(:expires_at) { 5.days.from_now }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { "Tell #{user.partner.first_name} you're here" }
      let(:body) { 'Welcome to Zeta. Your account is now open.' }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'overview',
          team_id: account.team.id
        )
      end
      let(:no_rollup) { true }
      let(:team) { account.team }
    end

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'Say 👋.' }
    end

    it 'does not send the mailer for the primary user' do
      expect(UserMailer).to_not receive(:partner_claimed)
      subject.process
    end

    context 'user is not primary' do
      let!(:user) { create(:user, :with_partner, user_type: 'partner') }
      before { user.partner.update(user_type: 'primary') }

      it 'sends the partner claimed mailer' do
        mailer_obj = UserMailer.partner_claimed(user: user.partner)
        expect(mailer_obj).to receive(:deliver)
        expect(UserMailer).to receive(:partner_claimed).with(
          user: user.partner
        ).and_return mailer_obj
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
