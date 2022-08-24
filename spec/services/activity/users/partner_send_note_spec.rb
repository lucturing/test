require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Users::PartnerSendNote do
  let(:user) do
    create(:user, pfm_user: create(:pfm_user, first_name: "O'brien"))
  end
  let(:partner) do
    create(:user, pfm_user: create(:pfm_user, first_name: 'Gerald'))
  end

  let!(:third_partner) { create(:user, pfm_user: create(:pfm_user)) }
  let!(:fourth_partner) { create(:user, pfm_user: create(:pfm_user)) }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

  let!(:account) do
    create(:account, owners: [user, partner], team: create(:team))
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
      let(:title) { 'Team work makes the dream work' }
      let(:body) do
        "Zeta makes it easy to send #{user.partner.first_name} a note."
      end
      let(:expires_at) { 5.days.from_now }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Team work makes the dream work' }
      let(:body) do
        "Zeta makes it easy to send #{user.partner.first_name} a note."
      end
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

    context 'with  2 partners' do
      let!(:ownership) do
        create(:account_ownership, account: account, user: third_partner)
      end
      it 'returns the corect push body' do
        partners = [third_partner, partner]

        expect(subject.body).to eq(
          "Zeta makes it easy to send #{multi_partner_name_string(partners)} a note."
        )
      end
    end

    context 'with 3 partners' do
      let!(:ownership) do
        create(:account_ownership, account: account, user: third_partner)
      end
      let!(:ownership2) do
        create(:account_ownership, account: account, user: fourth_partner)
      end
      it 'returns the corect push body' do
        partners = [fourth_partner, third_partner, partner]

        expect(subject.body).to eq(
          "Zeta makes it easy to send #{third_partner.first_name}, #{fourth_partner.first_name} & #{partner.first_name} a note."
        )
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
