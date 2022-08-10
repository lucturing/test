require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Holidays::FundReminder do
  let(:user) { create :user, :with_partner }
  let(:partner) { user.partner }
  let!(:account) do
    create(
      :account,
      :with_team,
      account_type: 'individual',
      owners: [user, partner]
    )
  end
  let(:team) { account.team }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: event_meta
    )
  end

  let(:new_year) { described_class::NEW_YEAR }

  let(:subject) { described_class.new(activity_event: event) }
  let(:event_meta) { { account_id: account.id } }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'holiday_fund_reminder'
    end

    it 'has the correct value for CURRENT_YEAR' do
      expect(described_class::CURRENT_YEAR).to eq 2022
    end

    it 'has the correct value for NEW_YEAR' do
      expect(described_class::NEW_YEAR).to eq 2023
    end
  end

  describe '#process' do
    context 'provided invalid date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :may_9 } }
      it 'does not send a push notification' do
        expect { subject.process }.to_not(change { PushEvent.count })
      end
    end

    context 'provided Dec 20 date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :dec_22 } }

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '‘Tis the Season 🎄' }
        let(:body) do
          "Get your Zeta cards for the holidays - simply make your first deposit (cash, not coal) and we'll send 'em your way."
        end
        let(:meta) { { 'account_id' => account.id, 'date_slug' => 'dec_22' } }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'returns the correct body for joint accounts' do
        account.update(account_type: 'joint')

        expect(subject.joint_account_body).to eq(
          "Get your Zeta cards for the holidays - simply make your first deposit (cash, not coal) and we'll send 'em your way."
        )
      end
    end

    context 'provided Dec 24 date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :dec_24 } }

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Ho Ho Hold onto that cash 🎅🏾' }
        let(:body) do
          "Get jolly and make your first deposit to Zeta, so you can spend and save smarter together in #{new_year}."
        end
        let(:meta) { { 'account_id' => account.id, 'date_slug' => 'dec_24' } }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'returns the correct body for joint accounts' do
        account.update(account_type: 'joint')

        expect(subject.joint_account_body).to eq(
          "Get jolly and make your first deposit to Zeta, so you and #{partner.first_name} can spend and save smarter together in #{new_year}."
        )
      end
    end

    context 'provided Dec 28 date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :dec_28 } }

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { "Close out #{described_class::CURRENT_YEAR} strong 💪" }
        let(:body) { 'Fund your Zeta account and get those finances on track.' }
        let(:meta) { { 'account_id' => account.id, 'date_slug' => 'dec_28' } }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'returns the correct body for joint accounts' do
        account.update(account_type: 'joint')

        expect(subject.joint_account_body).to eq(
          "Fund your Zeta account and get those finances with #{partner.first_name} on track."
        )
      end
    end

    context 'provided Dec 31 date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :dec_31 } }

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '🎊 Don’t wait until the ball drops..' }
        let(:body) do
          "Add funds to your Zeta account and get going on your top goal for #{new_year}."
        end
        let(:meta) { { 'account_id' => account.id, 'date_slug' => 'dec_31' } }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'returns the correct body for joint accounts' do
        account.update(account_type: 'joint')
        expect(subject.joint_account_body).to eq(
          "Add funds to your Zeta account and get going on Team #{team.name} top goal for #{new_year}."
        )
      end
    end

    context 'provided Jan 4 date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :jan_4 } }

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Get on the right track 🏃' }
        let(:body) do
          "Fund your Zeta account to get your spending & savings automated in #{new_year}."
        end
        let(:meta) { { 'account_id' => account.id, 'date_slug' => 'jan_4' } }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'returns the correct body for joint accounts' do
        account.update(account_type: 'joint')
        expect(subject.joint_account_body).to eq(
          "Fund your Zeta account to get your spending & savings automated in #{new_year}."
        )
      end
    end

    context 'provided Jan 10 date slug' do
      let(:event_meta) { { account_id: account.id, date_slug: :jan_10 } }

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Start making #moneymoves 🕺' }
        let(:body) do
          'Fund your Zeta account and get those #NewYearNewYou finances with on track.'
        end
        let(:meta) { { 'account_id' => account.id, 'date_slug' => 'jan_10' } }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
      it 'returns the correct body for joint accounts' do
        account.update(account_type: 'joint')

        expect(subject.joint_account_body).to eq(
          "Fund your Zeta account and get those #NewYearNewYou finances with #{partner.first_name} on track."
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
